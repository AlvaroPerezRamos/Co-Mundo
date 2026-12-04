// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Reglas del PIN de la zona de padres, su hash y el reto para recuperarlo.

/// Reglas del PIN de la zona de padres, su hash y el reto para recuperarlo.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

/// Reglas que debe cumplir el PIN y límites de intentos.
abstract final class ParentPinRules {
  /// Número de cifras del PIN.
  static const int length = 4;

  /// Intentos fallidos seguidos permitidos antes de bloquear la entrada.
  static const int maximumFailedAttempts = 5;

  /// Tiempo que la entrada queda bloqueada al agotar los intentos.
  static const Duration lockoutDuration = Duration(seconds: 60);

  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  /// Indica si [pin] tiene exactamente [length] cifras.
  static bool hasValidFormat(String pin) => pin.length == length && _digitsOnly.hasMatch(pin);

  /// Indica si [pin] es demasiado fácil de adivinar para un niño.
  ///
  /// Se rechazan las cifras repetidas (0000, 7777) y las escaleras
  /// ascendentes o descendentes (1234, 9876), que son lo primero que se prueba.
  static bool isTooObvious(String pin) {
    final digits = pin.codeUnits.map((codeUnit) => codeUnit - 0x30).toList();
    final allEqual = digits.every((digit) => digit == digits.first);
    var ascending = true;
    var descending = true;
    for (var index = 1; index < digits.length; index++) {
      if (digits[index] != digits[index - 1] + 1) ascending = false;
      if (digits[index] != digits[index - 1] - 1) descending = false;
    }
    return allEqual || ascending || descending;
  }

  /// Indica si [pin] se puede usar como PIN nuevo.
  static bool isAcceptable(String pin) => hasValidFormat(pin) && !isTooObvious(pin);
}

/// Calcula el hash con el que se guarda el PIN.
///
/// El PIN nunca se guarda en claro: se guarda `SHA-256(sal:PIN)` con una sal
/// aleatoria por instalación. Con solo 10 000 PIN posibles esto no impide un
/// ataque de fuerza bruta a quien ya tenga acceso a los datos de la app; lo que
/// evita es que el PIN se lea directamente. Frente a un niño delante de la
/// pantalla, la protección real es el bloqueo tras varios intentos fallidos.
abstract final class ParentPinHasher {
  /// Número de bytes aleatorios de la sal.
  static const int _saltLength = 16;

  /// Genera una sal aleatoria codificada en base64.
  static String newSalt([math.Random? random]) {
    final secureRandom = random ?? math.Random.secure();
    final saltBytes = List<int>.generate(_saltLength, (_) => secureRandom.nextInt(256));
    return base64Encode(saltBytes);
  }

  /// Devuelve el hash hexadecimal de [pin] con la sal [salt].
  static String hash({required String pin, required String salt}) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();
}

/// Multiplicación que hay que resolver para crear un PIN nuevo si se olvida.
///
/// Dos números de dos cifras: un adulto la resuelve (con calculadora si hace
/// falta) y a un niño de la edad de la app le resulta muy difícil.
final class AdultChallenge {
  /// Crea un reto con los factores indicados.
  const AdultChallenge({required this.leftFactor, required this.rightFactor});

  /// Crea un reto con factores aleatorios entre [_minimumFactor] y [_maximumFactor].
  factory AdultChallenge.random([math.Random? random]) {
    final generator = random ?? math.Random();
    int nextFactor() => _minimumFactor + generator.nextInt(_maximumFactor - _minimumFactor + 1);
    return AdultChallenge(leftFactor: nextFactor(), rightFactor: nextFactor());
  }

  /// Factor mínimo: evita productos que se saben de memoria (tablas hasta el 10).
  static const int _minimumFactor = 13;

  /// Factor máximo: el resultado sigue siendo de cuatro cifras como mucho.
  static const int _maximumFactor = 49;

  /// Primer factor.
  final int leftFactor;

  /// Segundo factor.
  final int rightFactor;

  /// Indica si [answer] (texto que escribe el adulto) es el resultado correcto.
  bool isSolvedBy(String answer) => int.tryParse(answer.trim()) == leftFactor * rightFactor;
}

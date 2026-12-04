// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Estado del PIN que protege la zona de padres.

/// Estado del PIN que protege la zona de padres.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/security/parent_pin.dart';
import 'providers.dart';

/// Resultado de comprobar un PIN.
enum PinCheckOutcome {
  /// El PIN es correcto: se abre la zona de padres.
  accepted,

  /// El PIN es incorrecto, pero quedan intentos.
  rejected,

  /// Se han agotado los intentos: la entrada está bloqueada un tiempo.
  locked,
}

/// Estado del PIN de la zona de padres.
final class ParentLockState {
  /// Crea el estado.
  const ParentLockState({required this.hasPin, this.failedAttempts = 0, this.lockedUntil});

  /// Si el adulto ya ha creado un PIN.
  final bool hasPin;

  /// Intentos fallidos seguidos desde el último acierto.
  final int failedAttempts;

  /// Momento hasta el que la entrada está bloqueada, o `null` si no lo está.
  final DateTime? lockedUntil;

  /// Intentos que quedan antes del bloqueo.
  int get remainingAttempts => ParentPinRules.maximumFailedAttempts - failedAttempts;

  /// Indica si la entrada está bloqueada en el instante [now].
  bool isLockedAt(DateTime now) {
    final lockEnd = lockedUntil;
    return lockEnd != null && now.isBefore(lockEnd);
  }
}

/// Crea, comprueba y cambia el PIN de la zona de padres.
///
/// Guarda en `SharedPreferences` la sal, el hash, los intentos fallidos y el
/// fin del bloqueo. Los dos últimos también se guardan para que cerrar y abrir
/// la app no reinicie la cuenta de intentos.
class ParentLockController extends Notifier<ParentLockState> {
  static const String _saltKey = 'co_mundo.parent_pin.salt';
  static const String _hashKey = 'co_mundo.parent_pin.hash';
  static const String _failedAttemptsKey = 'co_mundo.parent_pin.failed_attempts';
  static const String _lockedUntilKey = 'co_mundo.parent_pin.locked_until';

  /// Reloj del controlador.
  ///
  /// Las pantallas lo usan para calcular la cuenta atrás con la misma hora que
  /// el bloqueo; los tests lo sustituyen para no esperar el bloqueo real.
  DateTime Function() clock = DateTime.now;

  @override
  ParentLockState build() {
    final preferences = ref.read(sharedPreferencesProvider);
    final lockedUntilMilliseconds = preferences.getInt(_lockedUntilKey);
    return ParentLockState(
      hasPin: preferences.getString(_hashKey) != null && preferences.getString(_saltKey) != null,
      failedAttempts: preferences.getInt(_failedAttemptsKey) ?? 0,
      lockedUntil: lockedUntilMilliseconds == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lockedUntilMilliseconds),
    );
  }

  /// Guarda [pin] como PIN nuevo y reinicia los intentos.
  ///
  /// Lanza [ArgumentError] si el PIN no cumple [ParentPinRules.isAcceptable]:
  /// la pantalla debe comprobarlo antes para poder explicar el motivo.
  Future<void> createPin(String pin) async {
    if (!ParentPinRules.isAcceptable(pin)) {
      throw ArgumentError.value(pin, 'pin', 'El PIN no cumple las reglas');
    }
    final preferences = ref.read(sharedPreferencesProvider);
    final salt = ParentPinHasher.newSalt();
    await preferences.setString(_saltKey, salt);
    await preferences.setString(_hashKey, ParentPinHasher.hash(pin: pin, salt: salt));
    await _saveAttempts(failedAttempts: 0, lockedUntil: null);
    state = const ParentLockState(hasPin: true);
  }

  /// Comprueba [pin] y actualiza los intentos.
  ///
  /// Si la entrada está bloqueada, devuelve [PinCheckOutcome.locked] sin
  /// comprobar el PIN, para que no se puedan seguir probando durante el bloqueo.
  Future<PinCheckOutcome> verify(String pin) async {
    final now = clock();
    if (state.isLockedAt(now)) return PinCheckOutcome.locked;

    final preferences = ref.read(sharedPreferencesProvider);
    final salt = preferences.getString(_saltKey);
    final storedHash = preferences.getString(_hashKey);
    final pinMatches = salt != null && storedHash != null && ParentPinHasher.hash(pin: pin, salt: salt) == storedHash;
    if (pinMatches) {
      await _saveAttempts(failedAttempts: 0, lockedUntil: null);
      return PinCheckOutcome.accepted;
    }

    // Si el bloqueo anterior ya terminó, se empieza a contar de nuevo.
    final previousFailures = state.lockedUntil == null ? state.failedAttempts : 0;
    final failedAttempts = previousFailures + 1;
    if (failedAttempts >= ParentPinRules.maximumFailedAttempts) {
      await _saveAttempts(failedAttempts: failedAttempts, lockedUntil: now.add(ParentPinRules.lockoutDuration));
      return PinCheckOutcome.locked;
    }
    await _saveAttempts(failedAttempts: failedAttempts, lockedUntil: null);
    return PinCheckOutcome.rejected;
  }

  Future<void> _saveAttempts({required int failedAttempts, required DateTime? lockedUntil}) async {
    final preferences = ref.read(sharedPreferencesProvider);
    await preferences.setInt(_failedAttemptsKey, failedAttempts);
    if (lockedUntil == null) {
      await preferences.remove(_lockedUntilKey);
    } else {
      await preferences.setInt(_lockedUntilKey, lockedUntil.millisecondsSinceEpoch);
    }
    state = ParentLockState(hasPin: state.hasPin, failedAttempts: failedAttempts, lockedUntil: lockedUntil);
  }
}

/// Estado y acciones del PIN de la zona de padres.
final parentLockProvider = NotifierProvider<ParentLockController, ParentLockState>(ParentLockController.new);

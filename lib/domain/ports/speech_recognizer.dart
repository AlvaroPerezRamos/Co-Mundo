// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato del reconocimiento de voz en el dispositivo.

/// Contrato del reconocimiento de voz en el dispositivo.
library;

import 'package:flutter/foundation.dart';

/// Reconocimiento de voz que se ejecuta dentro del móvil.
///
/// Por privacidad, las implementaciones nunca deben usar un reconocedor en
/// red: si no hay uno local, [isOnDeviceAvailable] devuelve `false` y la app
/// envía el audio directamente al modelo.
abstract interface class SpeechRecognizer {
  /// Descripción del estado del reconocedor (para el diagnóstico).
  String get description;

  /// Indica si está escuchando ahora mismo.
  bool get isListening;

  /// Se incrementa cada vez que el reconocedor deja de escuchar.
  ValueListenable<int> get stoppedCount;

  /// Indica si se puede reconocer [localeTag] dentro del móvil.
  Future<bool> isOnDeviceAvailable(String localeTag);

  /// Empieza a escuchar mientras el niño mantenga pulsada la oreja.
  ///
  /// Si el niño hace una pausa, sigue escuchando y concatena lo que oye.
  /// Devuelve `false` si no se pudo empezar.
  Future<bool> startHeldListening({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  });

  /// Deja de escuchar y devuelve todo lo entendido.
  Future<String> stopHeldListening();

  /// Escucha unos segundos (por ejemplo, para la orden «saca la foto»).
  /// Devuelve `false` si no se pudo empezar.
  Future<bool> startShortListening({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  });

  /// Cancela cualquier escucha en curso sin devolver resultado.
  Future<void> cancel();

  /// Libera los recursos del reconocedor.
  Future<void> dispose();
}

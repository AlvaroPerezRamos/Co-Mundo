// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato del micrófono.

/// Contrato del micrófono.
library;

import 'package:flutter/foundation.dart';

import '../models/permission_outcome.dart';
import '../models/recorded_audio.dart';

/// Grabación de la voz del niño (la oreja del personaje).
abstract interface class VoiceRecorder {
  /// Nivel de voz entre 0 y 1 mientras se graba; anima las ondas de la oreja.
  ValueListenable<double> get inputLevel;

  /// Comprueba el permiso de micrófono y lo pide si hace falta.
  Future<PermissionOutcome> ensurePermission();

  /// Empieza a grabar en WAV de 16 kHz mono, el formato que espera el modelo.
  Future<void> start();

  /// Para la grabación y devuelve el audio en memoria, o `null` si no hay.
  Future<RecordedAudio?> stop();

  /// Cancela la grabación y descarta el audio.
  Future<void> cancel();

  /// Libera los recursos del micrófono.
  Future<void> dispose();
}

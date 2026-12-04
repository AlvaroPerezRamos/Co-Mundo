// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Audio grabado por el micrófono.

/// Audio grabado por el micrófono.
library;

import 'dart:typed_data';

/// Grabación terminada, en memoria.
final class RecordedAudio {
  /// Crea una grabación.
  const RecordedAudio({required this.wavBytes, required this.duration});

  /// Audio WAV de 16 kHz, mono, 16 bits.
  final Uint8List wavBytes;

  /// Duración de la grabación.
  final Duration duration;
}

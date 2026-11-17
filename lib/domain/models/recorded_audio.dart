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

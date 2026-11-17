/// Pregunta del niño, tal como llega al servicio de conversación.
library;

import 'dart:typed_data';

/// Pregunta del niño. Puede llegar como texto (transcrita por el reconocedor
/// del móvil o escrita en el diagnóstico) o como audio para el modelo.
sealed class ChildQuestion {
  /// Constructor base de las preguntas.
  const ChildQuestion();

  /// Texto que se guarda en el historial de la conversación.
  String get historyText;
}

/// Pregunta en texto.
final class TextQuestion extends ChildQuestion {
  /// Crea una pregunta con el [text] indicado.
  const TextQuestion(this.text);

  /// Texto de la pregunta.
  final String text;

  @override
  String get historyText => text;
}

/// Pregunta grabada, que se envía como audio al modelo.
final class AudioQuestion extends ChildQuestion {
  /// Crea una pregunta a partir de un WAV de 16 kHz mono.
  const AudioQuestion(this.wavBytes);

  /// Audio WAV de 16 kHz, mono, 16 bits.
  final Uint8List wavBytes;

  @override
  String get historyText => '(pregunta por voz)';
}

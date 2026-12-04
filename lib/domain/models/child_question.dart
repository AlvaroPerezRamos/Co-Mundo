// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Pregunta del niño, tal como llega al servicio de conversación.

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

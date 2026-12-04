// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Turno de conversación entre el niño y el personaje.

/// Turno de conversación entre el niño y el personaje.
library;

/// Una pregunta del niño y la respuesta que se le dio.
final class ConversationTurn {
  /// Crea un turno.
  const ConversationTurn({required this.question, required this.answer});

  /// Lo que preguntó el niño.
  final String question;

  /// Lo que respondió el personaje (solo el texto que superó el filtro).
  final String answer;

  /// Representación serializable para guardar el turno en disco.
  Map<String, String> toJson() => {'pregunta': question, 'respuesta': answer};
}

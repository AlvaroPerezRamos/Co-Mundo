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

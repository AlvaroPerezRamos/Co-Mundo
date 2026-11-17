/// Contrato del almacenamiento de recuerdos.
library;

import 'dart:typed_data';

import '../models/conversation_turn.dart';

/// Recuerdos guardados en el dispositivo (foto y conversación).
///
/// Solo se escribe si el adulto activa «Guardar recuerdos».
abstract interface class MemoryRepository {
  /// Guarda o actualiza el recuerdo [conversationId].
  Future<void> save({
    required String conversationId,
    required Uint8List? photo,
    required List<ConversationTurn> turns,
  });

  /// Número de recuerdos guardados.
  Future<int> count();

  /// Borra todos los recuerdos.
  Future<void> clear();
}

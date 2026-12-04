// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato del almacenamiento de recuerdos.

/// Contrato del almacenamiento de recuerdos.
library;

import 'dart:typed_data';

import '../models/conversation_turn.dart';

/// Recuerdos guardados en el dispositivo (foto y conversación).
///
/// Solo se escribe si el adulto activa «Guardar recuerdos».
abstract interface class MemoryRepository {
  /// Guarda o actualiza el recuerdo [conversationId].
  Future<void> save({required String conversationId, required Uint8List? photo, required List<ConversationTurn> turns});

  /// Número de recuerdos guardados.
  Future<int> count();

  /// Borra todos los recuerdos.
  Future<void> clear();
}

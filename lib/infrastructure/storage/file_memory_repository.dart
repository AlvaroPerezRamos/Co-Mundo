// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [MemoryRepository] con ficheros en el almacenamiento privado.

/// Implementación de [MemoryRepository] con ficheros en el almacenamiento privado.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models/conversation_turn.dart';
import '../../domain/ports/memory_repository.dart';

/// Guarda cada recuerdo en una carpeta con `turnos.json` y, si la hay, `foto.jpg`.
///
/// Los datos quedan en el almacenamiento privado de la app y están excluidos
/// de las copias de seguridad (`data_extraction_rules.xml`).
class FileMemoryRepository implements MemoryRepository {
  static const String _memoriesFolderName = 'recuerdos';

  Future<Directory> _memoriesDirectory() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final memoriesDirectory = Directory('${documentsDirectory.path}/$_memoriesFolderName');
    if (!await memoriesDirectory.exists()) await memoriesDirectory.create(recursive: true);
    return memoriesDirectory;
  }

  @override
  Future<void> save({
    required String conversationId,
    required Uint8List? photo,
    required List<ConversationTurn> turns,
  }) async {
    try {
      final memoriesDirectory = await _memoriesDirectory();
      final memoryDirectory = Directory('${memoriesDirectory.path}/$conversationId');
      if (!await memoryDirectory.exists()) await memoryDirectory.create(recursive: true);
      final serializedTurns = jsonEncode([for (final turn in turns) turn.toJson()]);
      await File('${memoryDirectory.path}/turnos.json').writeAsString(serializedTurns);
      if (photo != null) await File('${memoryDirectory.path}/foto.jpg').writeAsBytes(photo);
    } on FileSystemException catch (error) {
      debugPrint('Guardado del recuerdo: ${error.message}');
    }
  }

  @override
  Future<int> count() async {
    try {
      final memoriesDirectory = await _memoriesDirectory();
      return await memoriesDirectory.list().where((entity) => entity is Directory).length;
    } on FileSystemException catch (error) {
      debugPrint('Recuento de recuerdos: ${error.message}');
      return 0;
    }
  }

  @override
  Future<void> clear() async {
    try {
      final memoriesDirectory = await _memoriesDirectory();
      if (await memoriesDirectory.exists()) await memoriesDirectory.delete(recursive: true);
    } on FileSystemException catch (error) {
      debugPrint('Borrado de recuerdos: ${error.message}');
    }
  }
}

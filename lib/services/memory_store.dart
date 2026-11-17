import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Recuerdos en disco. SOLO se escribe si el adulto activa «Guardar recuerdos».
/// Nada sale del dispositivo.
class MemoryStore {
  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/recuerdos');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Guarda una conversación: un JSON con los turnos y, si hay, la foto.
  Future<void> save({
    required String id,
    Uint8List? photo,
    required List<Map<String, String>> turns,
  }) async {
    try {
      final dir = await _dir();
      final entry = Directory('${dir.path}/$id');
      if (!await entry.exists()) await entry.create(recursive: true);
      await File('${entry.path}/turnos.json').writeAsString(jsonEncode(turns));
      if (photo != null) await File('${entry.path}/foto.jpg').writeAsBytes(photo);
    } catch (e) {
      debugPrint('memoria: $e');
    }
  }

  /// Número de recuerdos guardados.
  Future<int> count() async {
    try {
      final dir = await _dir();
      var n = 0;
      await for (final e in dir.list()) {
        if (e is Directory) n++;
      }
      return n;
    } catch (_) {
      return 0;
    }
  }

  /// Borra todos los recuerdos.
  Future<void> clear() async {
    try {
      final dir = await _dir();
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (e) {
      debugPrint('memoria clear: $e');
    }
  }
}

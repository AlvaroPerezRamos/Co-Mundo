// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Gestión de los ficheros temporales de cámara y micrófono.

/// Gestión de los ficheros temporales de cámara y micrófono.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Utilidades para que ninguna foto ni grabación quede en disco.
abstract final class TemporaryFiles {
  /// Prefijo de los ficheros de grabación que crea la app.
  static const String recordingPrefix = 'pregunta_';

  /// Prefijo de las copias de la foto que se crean para detectar caras.
  static const String faceDetectionPrefix = 'caras_';

  /// Borra [path] sin lanzar errores si ya no existe.
  static Future<void> deleteQuietly(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException catch (error) {
      debugPrint('Borrado de $path: ${error.message}');
    }
  }

  /// Borra las grabaciones y fotos que hayan quedado de sesiones anteriores.
  static Future<void> purgeCaptures() async {
    try {
      final temporaryDirectory = await getTemporaryDirectory();
      await for (final entity in temporaryDirectory.list()) {
        if (entity is! File) continue;
        final fileName = entity.uri.pathSegments.isEmpty ? '' : entity.uri.pathSegments.last;
        final isCapture =
            fileName.startsWith(recordingPrefix) ||
            fileName.startsWith(faceDetectionPrefix) ||
            fileName.startsWith('CAP') ||
            fileName.endsWith('.jpg');
        if (isCapture) await deleteQuietly(entity.path);
      }
    } on FileSystemException catch (error) {
      debugPrint('Limpieza de temporales: ${error.message}');
    }
  }
}

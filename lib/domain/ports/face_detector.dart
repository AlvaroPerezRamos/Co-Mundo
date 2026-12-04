// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-01
// Versión: 1.0.0
// Descripción: Contrato del detector de caras.

/// Contrato del detector de caras.
library;

import 'dart:typed_data';

import '../models/face_region.dart';

/// Detecta caras humanas en una foto, dentro del dispositivo.
///
/// Se usa para ocultar las caras antes de que la foto llegue al modelo, se
/// muestre o se guarde.
abstract interface class FaceDetector {
  /// Devuelve las caras de [pngBytes], una imagen PNG de [width] × [height] píxeles.
  Future<List<FaceRegion>> detectFaces(Uint8List pngBytes, {required int width, required int height});

  /// Libera los recursos del detector.
  Future<void> dispose();
}

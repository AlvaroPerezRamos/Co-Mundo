// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-01
// Versión: 1.0.0
// Descripción: Implementación de [FaceDetector] con ML Kit.

/// Implementación de [FaceDetector] con ML Kit.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart' as mlkit;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/face_region.dart';
import '../../domain/ports/face_detector.dart';
import '../capture/temporary_files.dart';

/// Detector de caras de ML Kit, que usa los modelos de MediaPipe y se
/// ejecuta sin conexión dentro del móvil.
///
/// ML Kit solo lee imágenes comprimidas desde un fichero, así que la foto se
/// escribe un instante en la carpeta temporal y se borra al terminar.
class MlkitFaceDetector implements FaceDetector {
  /// Tamaño mínimo de cara, relativo al lado menor de la imagen. Con 0,05 se
  /// detectan también caras pequeñas o del fondo, a cambio de algo más de tiempo.
  static const double _minimumFaceSize = 0.05;

  final mlkit.FaceDetector _detector = mlkit.FaceDetector(
    options: mlkit.FaceDetectorOptions(
      // El modo preciso detecta mejor caras de perfil o pequeñas; para una
      // sola foto de 512 px el coste extra es de milisegundos.
      performanceMode: mlkit.FaceDetectorMode.accurate,
      minFaceSize: _minimumFaceSize,
    ),
  );

  @override
  Future<List<FaceRegion>> detectFaces(Uint8List pngBytes, {required int width, required int height}) async {
    final temporaryDirectory = await getTemporaryDirectory();
    final imagePath =
        '${temporaryDirectory.path}/${TemporaryFiles.faceDetectionPrefix}${DateTime.now().microsecondsSinceEpoch}.png';
    await File(imagePath).writeAsBytes(pngBytes, flush: true);
    try {
      final faces = await _detector.processImage(mlkit.InputImage.fromFilePath(imagePath));
      return [
        for (final face in faces)
          FaceRegion(
            left: face.boundingBox.left / width,
            top: face.boundingBox.top / height,
            width: face.boundingBox.width / width,
            height: face.boundingBox.height / height,
          ),
      ];
    } finally {
      await TemporaryFiles.deleteQuietly(imagePath);
    }
  }

  @override
  Future<void> dispose() => _detector.close();
}

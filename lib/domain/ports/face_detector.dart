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

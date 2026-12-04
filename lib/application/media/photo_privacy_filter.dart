// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-01
// Versión: 1.0.0
// Descripción: Protección de la privacidad de las personas que aparecen en la foto.

/// Protección de la privacidad de las personas que aparecen en la foto.
library;

import 'package:flutter/foundation.dart';

import '../../domain/ports/face_detector.dart';
import 'face_pixelator.dart';

/// Resultado de proteger una foto.
final class PrivatePhoto {
  /// Crea el resultado.
  const PrivatePhoto({required this.pngBytes, required this.hiddenFaces, this.detectionFailed = false});

  /// Foto que se puede usar en toda la app: modelo, pantalla y recuerdos.
  final Uint8List pngBytes;

  /// Número de caras pixeladas.
  final int hiddenFaces;

  /// Si el detector falló. En ese caso la foto va sin pixelar.
  final bool detectionFailed;
}

/// Pixela las caras de la foto antes de que se use en ningún sitio.
///
/// Se aplica nada más preparar la foto, de modo que la versión con caras
/// visibles no llega al modelo, a la pantalla ni a los recuerdos. Es una
/// medida más de protección, no una garantía: el detector puede no ver caras
/// de perfil, muy pequeñas o tapadas.
class PhotoPrivacyFilter {
  /// Crea el filtro sobre el [_faceDetector] indicado.
  PhotoPrivacyFilter({required this._faceDetector});

  final FaceDetector _faceDetector;

  /// Devuelve [pngBytes] (una imagen cuadrada de [sidePixels] px) con las caras pixeladas.
  Future<PrivatePhoto> protect(Uint8List pngBytes, {required int sidePixels}) async {
    try {
      final faces = await _faceDetector.detectFaces(pngBytes, width: sidePixels, height: sidePixels);
      final protectedBytes = await FacePixelator.pixelate(
        pngBytes,
        width: sidePixels,
        height: sidePixels,
        faces: faces,
      );
      return PrivatePhoto(pngBytes: protectedBytes, hiddenFaces: faces.length);
    } catch (error) {
      // Si el detector falla, el niño sigue pudiendo usar la app; el fallo se
      // ve en el diagnóstico. Todo sigue sin salir del móvil.
      debugPrint('Detección de caras: $error');
      return PrivatePhoto(pngBytes: pngBytes, hiddenFaces: 0, detectionFailed: true);
    }
  }
}

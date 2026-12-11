// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-01
// Versión: 1.0.0
// Descripción: Pixelado de las caras de una foto.

/// Pixelado de las caras de una foto.
library;

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/models/face_region.dart';

/// Pixela zonas de una imagen en la CPU.
///
/// Se pixela en vez de desenfocar porque un pixelado grueso no se puede
/// revertir: cada bloque guarda un solo color. Se hace en la CPU, en un isolate
/// aparte, por el mismo motivo que `PhotoPreparer`: leer los píxeles de la GPU
/// no es fiable en todos los móviles.
abstract final class FacePixelator {
  /// Bloques por lado de cada cara: con 6 no se distinguen rasgos.
  static const int defaultBlocksPerSide = 6;

  /// Margen que se añade alrededor de cada cara, relativo a su tamaño, para
  /// cubrir también pelo, orejas y barbilla que el detector deja fuera.
  static const double defaultMargin = 0.3;

  /// Devuelve [pngBytes] (de [width] × [height] píxeles) con [faces] pixeladas, en PNG.
  ///
  /// Si no hay caras, devuelve los mismos bytes sin volver a codificar.
  /// Lanza [FormatException] si la imagen no se puede leer.
  static Future<Uint8List> pixelate(
    Uint8List pngBytes, {
    required int width,
    required int height,
    required List<FaceRegion> faces,
    int blocksPerSide = defaultBlocksPerSide,
    double margin = defaultMargin,
  }) async {
    if (faces.isEmpty) return pngBytes;
    return Isolate.run(
      () =>
          _pixelate(pngBytes, width: width, height: height, faces: faces, blocksPerSide: blocksPerSide, margin: margin),
    );
  }

  /// Hace el trabajo de [pixelate] dentro del isolate.
  static Uint8List _pixelate(
    Uint8List pngBytes, {
    required int width,
    required int height,
    required List<FaceRegion> faces,
    required int blocksPerSide,
    required double margin,
  }) {
    final image = img.decodeImage(pngBytes);
    if (image == null) throw const FormatException('No se pudo leer la foto que hay que pixelar');

    for (final face in faces) {
      final faceArea = _expandedArea(face, width: image.width, height: image.height, margin: margin);
      if (faceArea == null) continue;
      final faceImage = img.copyCrop(
        image,
        x: faceArea.left,
        y: faceArea.top,
        width: faceArea.width,
        height: faceArea.height,
      );
      // Se reduce la cara a unos pocos píxeles haciendo la media de color y se
      // vuelve a ampliar sin suavizar, para que queden bloques de un solo color.
      final blocks = img.copyResize(
        faceImage,
        width: blocksPerSide,
        height: blocksPerSide,
        interpolation: img.Interpolation.average,
      );
      final pixelatedFace = img.copyResize(
        blocks,
        width: faceArea.width,
        height: faceArea.height,
        interpolation: img.Interpolation.nearest,
      );
      img.compositeImage(image, pixelatedFace, dstX: faceArea.left, dstY: faceArea.top, blend: img.BlendMode.direct);
    }
    return img.encodePng(image);
  }

  /// Zona de la cara en píxeles, ampliada con [margin] por cada lado y recortada
  /// a la imagen. Devuelve `null` si queda fuera de la imagen.
  static math.Rectangle<int>? _expandedArea(
    FaceRegion face, {
    required int width,
    required int height,
    required double margin,
  }) {
    final faceWidth = face.width * width;
    final faceHeight = face.height * height;
    final marginPixels = margin * math.max(faceWidth, faceHeight);
    final left = math.max(0, (face.left * width - marginPixels).floor());
    final top = math.max(0, (face.top * height - marginPixels).floor());
    final right = math.min(width, (face.left * width + faceWidth + marginPixels).ceil());
    final bottom = math.min(height, (face.top * height + faceHeight + marginPixels).ceil());
    if (right <= left || bottom <= top) return null;
    return math.Rectangle<int>(left, top, right - left, bottom - top);
  }
}

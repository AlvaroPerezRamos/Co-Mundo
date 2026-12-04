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

import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../domain/models/face_region.dart';

/// Pixela zonas de una imagen con el motor gráfico de Flutter.
///
/// Se pixela en vez de desenfocar porque un pixelado grueso no se puede
/// revertir: cada bloque guarda un solo color.
abstract final class FacePixelator {
  /// Bloques por lado de cada cara: con 6 no se distinguen rasgos.
  static const int defaultBlocksPerSide = 6;

  /// Margen que se añade alrededor de cada cara, relativo a su tamaño, para
  /// cubrir también pelo, orejas y barbilla que el detector deja fuera.
  static const double defaultMargin = 0.3;

  /// Devuelve [pngBytes] (de [width] × [height] píxeles) con [faces] pixeladas, en PNG.
  ///
  /// Si no hay caras, devuelve los mismos bytes sin volver a codificar.
  static Future<Uint8List> pixelate(
    Uint8List pngBytes, {
    required int width,
    required int height,
    required List<FaceRegion> faces,
    int blocksPerSide = defaultBlocksPerSide,
    double margin = defaultMargin,
  }) async {
    if (faces.isEmpty) return pngBytes;
    final codec = await ui.instantiateImageCodec(pngBytes);
    final sourceImage = (await codec.getNextFrame()).image;
    final imageBounds = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..drawImage(sourceImage, ui.Offset.zero, ui.Paint());
    final temporaryImages = <ui.Image>[];
    for (final face in faces) {
      final faceRect = _expandedRect(face, width: width, height: height, margin: margin).intersect(imageBounds);
      if (faceRect.isEmpty) continue;
      // Se reduce la cara a unos pocos píxeles y se vuelve a ampliar sin suavizar.
      final blocks = await _downscale(sourceImage, faceRect, blocksPerSide);
      temporaryImages.add(blocks);
      canvas.drawImageRect(
        blocks,
        ui.Rect.fromLTWH(0, 0, blocksPerSide.toDouble(), blocksPerSide.toDouble()),
        faceRect,
        ui.Paint()..filterQuality = ui.FilterQuality.none,
      );
    }
    final resultImage = await recorder.endRecording().toImage(width, height);
    final pngData = await resultImage.toByteData(format: ui.ImageByteFormat.png);

    for (final image in [sourceImage, resultImage, ...temporaryImages]) {
      image.dispose();
    }
    codec.dispose();
    if (pngData == null) throw StateError('No se pudo codificar la foto pixelada');
    return pngData.buffer.asUint8List();
  }

  /// Rectángulo de la cara en píxeles, ampliado con [margin] por cada lado.
  static ui.Rect _expandedRect(FaceRegion face, {required int width, required int height, required double margin}) {
    final faceRect = ui.Rect.fromLTWH(face.left * width, face.top * height, face.width * width, face.height * height);
    return faceRect.inflate(margin * (faceRect.width > faceRect.height ? faceRect.width : faceRect.height));
  }

  /// Copia [area] de [source] reducida a [side] × [side] píxeles, haciendo la media de color.
  static Future<ui.Image> _downscale(ui.Image source, ui.Rect area, int side) {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      source,
      area,
      ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    return recorder.endRecording().toImage(side, side);
  }
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Preparación de la foto antes de enviarla al modelo.

/// Preparación de la foto antes de enviarla al modelo.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../core/config/model_config.dart';

/// Recorta la foto a un cuadrado centrado y la reduce al tamaño de entrada
/// del modelo.
///
/// El recorte cuadrado coincide con lo que el niño veía dentro de la pupila
/// redonda, y al llegar ya al tamaño nativo el motor no deforma la imagen. La
/// decodificación la hace el motor gráfico de Flutter, no Dart.
abstract final class PhotoPreparer {
  /// Devuelve [jpegBytes] recortada y reducida a [sidePixels] × [sidePixels], en PNG.
  static Future<Uint8List> prepareForModel(Uint8List jpegBytes, {int sidePixels = ModelConfig.imageSidePixels}) async {
    // La decodificación aplica la rotación EXIF de la cámara.
    final codec = await ui.instantiateImageCodec(jpegBytes);
    final frame = await codec.getNextFrame();
    final sourceImage = frame.image;
    final cropSide = math.min(sourceImage.width, sourceImage.height).toDouble();
    final cropRect = ui.Rect.fromLTWH(
      (sourceImage.width - cropSide) / 2,
      (sourceImage.height - cropSide) / 2,
      cropSide,
      cropSide,
    );

    final pictureRecorder = ui.PictureRecorder();
    ui.Canvas(pictureRecorder).drawImageRect(
      sourceImage,
      cropRect,
      ui.Rect.fromLTWH(0, 0, sidePixels.toDouble(), sidePixels.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final preparedImage = await pictureRecorder.endRecording().toImage(sidePixels, sidePixels);
    final pngData = await preparedImage.toByteData(format: ui.ImageByteFormat.png);

    sourceImage.dispose();
    preparedImage.dispose();
    codec.dispose();
    if (pngData == null) throw StateError('No se pudo codificar la foto');
    return pngData.buffer.asUint8List();
  }
}

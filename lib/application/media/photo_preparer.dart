// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.1.0
// Descripción: Preparación de la foto antes de enviarla al modelo.

/// Preparación de la foto antes de enviarla al modelo.
library;

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../core/config/model_config.dart';

/// Recorta la foto a un cuadrado centrado y la reduce al tamaño de entrada
/// del modelo.
///
/// El recorte cuadrado coincide con lo que el niño veía dentro de la pupila
/// redonda, y al llegar ya al tamaño nativo el motor no deforma la imagen.
///
/// Todo se hace en la CPU, en un isolate aparte para no frenar la interfaz.
/// Antes se dibujaba con el motor gráfico de Flutter y se leían los píxeles de
/// la GPU, pero en algunos móviles (GPU Mali con Impeller y Vulkan) esa lectura
/// devolvía otro búfer: el modelo recibía la pantalla de la app en vez de la foto.
abstract final class PhotoPreparer {
  /// Devuelve [photoBytes] (JPEG, PNG o WebP) recortada y reducida a
  /// [sidePixels] × [sidePixels], en PNG.
  ///
  /// Lanza [FormatException] si la imagen no se puede leer.
  static Future<Uint8List> prepareForModel(Uint8List photoBytes, {int sidePixels = ModelConfig.imageSidePixels}) =>
      Isolate.run(() => _prepare(photoBytes, sidePixels));

  /// Hace el trabajo de [prepareForModel] dentro del isolate.
  static Uint8List _prepare(Uint8List photoBytes, int sidePixels) {
    final decodedImage = img.decodeImage(photoBytes);
    if (decodedImage == null) throw const FormatException('No se pudo leer la foto');
    // La cámara guarda la foto sin girar e indica el giro en los datos EXIF.
    final uprightImage = img.bakeOrientation(decodedImage);

    final cropSide = math.min(uprightImage.width, uprightImage.height);
    final squareImage = img.copyCrop(
      uprightImage,
      x: (uprightImage.width - cropSide) ~/ 2,
      y: (uprightImage.height - cropSide) ~/ 2,
      width: cropSide,
      height: cropSide,
    );
    // Al reducir se hace la media de cada zona, que evita los dientes de sierra;
    // si la foto es más pequeña que el tamaño del modelo, se interpola.
    final preparedImage = img.copyResize(
      squareImage,
      width: sidePixels,
      height: sidePixels,
      interpolation: cropSide > sidePixels ? img.Interpolation.average : img.Interpolation.linear,
    );
    return img.encodePng(preparedImage);
  }
}

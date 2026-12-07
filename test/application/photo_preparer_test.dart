// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-07
// Versión: 1.0.0
// Descripción: Tests de la preparación de la foto antes de enviarla al modelo.

import 'dart:typed_data';

import 'package:co_mundo/application/media/photo_preparer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Lado de la foto preparada en los tests, en píxeles.
const int preparedSide = 16;

/// Color de la zona que debe quedar dentro del recorte.
final img.ColorRgb8 insideColor = img.ColorRgb8(220, 30, 30);

/// Color de la zona que debe quedar fuera del recorte o en la otra mitad.
final img.ColorRgb8 otherColor = img.ColorRgb8(30, 30, 220);

/// Comprueba que [pixel] es claramente rojo, con margen para la compresión JPEG.
void expectRed(img.Pixel pixel) {
  expect(pixel.r, greaterThan(170));
  expect(pixel.b, lessThan(90));
}

/// Comprueba que [pixel] es claramente azul, con margen para la compresión JPEG.
void expectBlue(img.Pixel pixel) {
  expect(pixel.b, greaterThan(170));
  expect(pixel.r, lessThan(90));
}

void main() {
  test('recorta el cuadrado central y lo reduce al tamaño pedido', () async {
    // Foto apaisada de 120 × 80: el cuadrado central va de x = 20 a x = 100.
    final photo = img.Image(width: 120, height: 80);
    img.fill(photo, color: otherColor);
    img.fillRect(photo, x1: 20, y1: 0, x2: 99, y2: 79, color: insideColor);
    final jpegBytes = img.encodeJpg(photo, quality: 95);

    final pngBytes = await PhotoPreparer.prepareForModel(jpegBytes, sidePixels: preparedSide);
    final prepared = img.decodePng(pngBytes)!;

    expect(prepared.width, preparedSide);
    expect(prepared.height, preparedSide);
    // Las franjas azules de los lados se han quedado fuera del recorte.
    expectRed(prepared.getPixel(0, preparedSide ~/ 2));
    expectRed(prepared.getPixel(preparedSide - 1, preparedSide ~/ 2));
  });

  test('aplica el giro que indica el EXIF de la cámara', () async {
    // Mitad de arriba roja y de abajo azul, guardada como «girada 180°».
    final photo = img.Image(width: 64, height: 64);
    img.fill(photo, color: otherColor);
    img.fillRect(photo, x1: 0, y1: 0, x2: 63, y2: 31, color: insideColor);
    photo.exif.imageIfd.orientation = 3;
    final jpegBytes = img.encodeJpg(photo, quality: 95);

    final prepared = img.decodePng(await PhotoPreparer.prepareForModel(jpegBytes, sidePixels: preparedSide))!;

    // Tras aplicar el giro, el azul queda arriba y el rojo abajo.
    expectBlue(prepared.getPixel(preparedSide ~/ 2, 1));
    expectRed(prepared.getPixel(preparedSide ~/ 2, preparedSide - 2));
  });

  test('una foto que no se puede leer lanza FormatException', () async {
    final notAnImage = Uint8List.fromList(List<int>.filled(32, 7));
    await expectLater(PhotoPreparer.prepareForModel(notAnImage), throwsFormatException);
  });
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-01
// Versión: 1.0.0
// Descripción: Tests del pixelado de caras antes de usar la foto.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:co_mundo/application/media/photo_privacy_filter.dart';
import 'package:co_mundo/domain/models/face_region.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

/// Lado de las imágenes de prueba, en píxeles.
const int imageSide = 64;

/// Crea un PNG de tablero de ajedrez con casillas de 2 px, que el pixelado
/// convierte en un gris uniforme.
Future<Uint8List> checkerboardPng() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final whitePaint = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
  final blackPaint = ui.Paint()..color = const ui.Color(0xFF000000);
  for (var row = 0; row < imageSide ~/ 2; row++) {
    for (var column = 0; column < imageSide ~/ 2; column++) {
      canvas.drawRect(ui.Rect.fromLTWH(column * 2.0, row * 2.0, 2, 2), (row + column).isEven ? whitePaint : blackPaint);
    }
  }
  final image = await recorder.endRecording().toImage(imageSide, imageSide);
  final pngData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return pngData!.buffer.asUint8List();
}

/// Devuelve los píxeles RGBA de [pngBytes].
Future<Uint8List> rgbaPixels(Uint8List pngBytes) async {
  final codec = await ui.instantiateImageCodec(pngBytes);
  final image = (await codec.getNextFrame()).image;
  final rgbaData = await image.toByteData();
  image.dispose();
  codec.dispose();
  return rgbaData!.buffer.asUint8List();
}

/// Valor del canal rojo del píxel ([column], [row]).
int redAt(Uint8List rgba, int column, int row) => rgba[(row * imageSide + column) * 4];

void main() {
  late FakeFaceDetector faceDetector;
  late PhotoPrivacyFilter privacyFilter;

  setUp(() {
    faceDetector = FakeFaceDetector();
    privacyFilter = PhotoPrivacyFilter(faceDetector: faceDetector);
  });

  testWidgets('pixela la zona de la cara y deja intacto el resto', (tester) async {
    await tester.runAsync(() async {
      final original = await checkerboardPng();
      // Cara de 16 × 16 px en (16, 16); con el margen ocupa unos 11–37 px.
      faceDetector.facesToReport = const [FaceRegion(left: 0.25, top: 0.25, width: 0.25, height: 0.25)];

      final privatePhoto = await privacyFilter.protect(original, sidePixels: imageSide);
      final originalPixels = await rgbaPixels(original);
      final protectedPixels = await rgbaPixels(privatePhoto.pngBytes);

      expect(privatePhoto.hiddenFaces, 1);
      // Dentro de la cara, el tablero (0 o 255) se ha convertido en gris.
      final faceRed = redAt(protectedPixels, 20, 20);
      expect(faceRed, inExclusiveRange(40, 215));
      // Lejos de la cara, cada píxel sigue igual que en el original.
      expect(redAt(protectedPixels, 56, 56), redAt(originalPixels, 56, 56));
      expect(redAt(protectedPixels, 57, 56), redAt(originalPixels, 57, 56));
    });
  });

  testWidgets('sin caras devuelve la misma foto', (tester) async {
    await tester.runAsync(() async {
      final original = await checkerboardPng();
      final privatePhoto = await privacyFilter.protect(original, sidePixels: imageSide);
      expect(privatePhoto.hiddenFaces, 0);
      expect(privatePhoto.pngBytes, same(original));
    });
  });

  testWidgets('si el detector falla, la app sigue y lo indica', (tester) async {
    await tester.runAsync(() async {
      final original = await checkerboardPng();
      faceDetector.failDetection = true;
      final privatePhoto = await privacyFilter.protect(original, sidePixels: imageSide);
      expect(privatePhoto.detectionFailed, isTrue);
      expect(privatePhoto.pngBytes, same(original));
    });
  });
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-05
// Versión: 1.0.0
// Descripción: Tests del dibujo del tutorial sobre cómo hacer una buena foto.

import 'dart:io';

import 'package:co_mundo/presentation/widgets/photo_tips_illustration.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada ejemplo de foto tiene su PNG, su fuente SVG y está declarado en pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/tutorial/'));
    for (final assetPath in PhotoTipsIllustration.assetPaths) {
      expect(File(assetPath).existsSync(), isTrue, reason: 'Falta $assetPath');
      final svgPath = assetPath.replaceFirst('assets/', 'design/').replaceFirst('.png', '.svg');
      expect(File(svgPath).existsSync(), isTrue, reason: 'Falta $svgPath');
    }
  });

  testWidgets('se dibuja con sus cuatro etiquetas y cabe en el hueco del tutorial', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 320,
            height: 220,
            child: PhotoTipsIllustration(
              goodLabel: '¡Así sí!',
              darkLabel: 'Poca luz',
              clutteredLabel: 'Muchas cosas',
              farLabel: 'Muy lejos',
            ),
          ),
        ),
      ),
    );
    for (final label in ['¡Así sí!', 'Poca luz', 'Muchas cosas', 'Muy lejos']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}

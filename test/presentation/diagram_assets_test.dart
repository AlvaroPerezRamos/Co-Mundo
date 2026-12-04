// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tests de que cada tema de diagrama tiene su dibujo y su fuente SVG.

import 'dart:io';

import 'package:co_mundo/domain/models/diagram_topic.dart';
import 'package:co_mundo/presentation/widgets/diagram_artwork.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada tema de diagrama tiene su dibujo y su fuente SVG', () {
    for (final topic in DiagramTopic.values) {
      expect(File(DiagramArtwork.assetPath(topic)).existsSync(), isTrue, reason: 'Falta el PNG de ${topic.toolId}');
      expect(
        File('design/diagrams/${topic.toolId}.svg').existsSync(),
        isTrue,
        reason: 'Falta el SVG de ${topic.toolId}',
      );
    }
  });
}

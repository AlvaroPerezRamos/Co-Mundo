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

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Dibujo de un diagrama con sus etiquetas traducidas.

/// Dibujo de un diagrama con sus etiquetas traducidas.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/diagram_topic.dart';
import '../../l10n/app_localizations.dart';

/// Etiqueta de una parte del dibujo, situada en el lienzo original de 400 × 300.
final class _DiagramLabel {
  const _DiagramLabel({required this.text, required this.x, required this.y});

  /// Texto de la etiqueta en el idioma de la interfaz.
  final String Function(AppLocalizations l10n) text;

  /// Centro de la etiqueta en el lienzo: donde termina la línea guía del dibujo.
  final double x;
  final double y;
}

/// Dibujo de [topic] a la proporción 4:3, con o sin las etiquetas de sus partes.
///
/// El dibujo es un PNG (`assets/diagrams/`) generado a partir del SVG de
/// `design/diagrams/`. Las etiquetas no están en la imagen: se ponen aquí
/// encima, en el punto donde termina cada línea guía, para que se traduzcan
/// con los ARB como el resto de la interfaz.
class DiagramArtwork extends StatelessWidget {
  /// Crea el dibujo.
  const DiagramArtwork({super.key, required this.topic, this.showLabels = false});

  /// Tema del diagrama.
  final DiagramTopic topic;

  /// Si se muestran las etiquetas. En la tarjeta pequeña no caben legibles.
  final bool showLabels;

  /// Medidas del lienzo de los SVG; las posiciones de las etiquetas están en estas unidades.
  static const double _canvasWidth = 400;
  static const double _canvasHeight = 300;

  /// Ruta del dibujo de [topic].
  static String assetPath(DiagramTopic topic) => 'assets/diagrams/${topic.toolId}.png';

  static List<_DiagramLabel> _labelsFor(DiagramTopic topic) => switch (topic) {
    DiagramTopic.plantParts => [
      _DiagramLabel(text: (l10n) => l10n.diagramLabelFlower, x: 300, y: 40),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelLeaves, x: 78, y: 94),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelStem, x: 318, y: 186),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelRoots, x: 322, y: 262),
    ],
    DiagramTopic.waterCycle => [
      _DiagramLabel(text: (l10n) => l10n.diagramLabelSun, x: 58, y: 124),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelVapour, x: 82, y: 186),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelCloud, x: 356, y: 40),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelRain, x: 356, y: 140),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelRiver, x: 356, y: 222),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelSea, x: 60, y: 280),
    ],
    DiagramTopic.insectParts => [
      _DiagramLabel(text: (l10n) => l10n.diagramLabelAntennae, x: 54, y: 34),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelHead, x: 84, y: 274),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelThorax, x: 178, y: 84),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelAbdomen, x: 322, y: 62),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelLegs, x: 316, y: 270),
    ],
    DiagramTopic.butterflyLifeCycle => [
      _DiagramLabel(text: (l10n) => l10n.diagramLabelEgg, x: 200, y: 20),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelCaterpillar, x: 346, y: 194),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelChrysalis, x: 290, y: 268),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelButterfly, x: 60, y: 214),
    ],
    DiagramTopic.birdParts => [
      _DiagramLabel(text: (l10n) => l10n.diagramLabelBeak, x: 346, y: 58),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelWing, x: 148, y: 60),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelTail, x: 54, y: 274),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelFeet, x: 304, y: 272),
    ],
    DiagramTopic.dayAndNight => [
      _DiagramLabel(text: (l10n) => l10n.diagramLabelSun, x: 62, y: 232),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelDay, x: 232, y: 150),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelNight, x: 314, y: 150),
      _DiagramLabel(text: (l10n) => l10n.diagramLabelEarthTurns, x: 272, y: 20),
    ],
  };

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _canvasWidth / _canvasHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          // El texto crece con el dibujo, pero nunca baja de lo legible.
          final fontSize = (width * 13 / _canvasWidth).clamp(11.0, 24.0);
          final l10n = AppLocalizations.of(context);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: Image.asset(assetPath(topic), fit: BoxFit.contain, excludeFromSemantics: true)),
              if (showLabels)
                for (final label in _labelsFor(topic))
                  Positioned(
                    left: label.x / _canvasWidth * width,
                    top: label.y / _canvasHeight * height,
                    child: FractionalTranslation(
                      // Centra la etiqueta en su punto en vez de colgarla de él.
                      translation: const Offset(-0.5, -0.5),
                      child: _LabelChip(text: label.text(l10n), fontSize: fontSize),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// Etiqueta blanca con borde, como las de la vista previa del diseño.
class _LabelChip extends StatelessWidget {
  const _LabelChip({required this.text, required this.fontSize});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.5, vertical: fontSize * 0.15),
      decoration: BoxDecoration(
        color: Palette.bubble,
        borderRadius: BorderRadius.circular(fontSize),
        border: Border.all(color: Palette.ink, width: 1.5),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800, color: Palette.ink, height: 1.1),
      ),
    );
  }
}

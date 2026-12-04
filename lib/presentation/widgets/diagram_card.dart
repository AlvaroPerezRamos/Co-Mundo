// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tarjeta que enseña el diagrama que ha pedido el modelo.

/// Tarjeta que enseña el diagrama que ha pedido el modelo.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/diagram_topic.dart';
import '../../l10n/app_localizations.dart';
import 'diagram_artwork.dart';

/// Diagrama de un tema de [DiagramTopic], con su título.
///
/// En pequeño se ve solo el dibujo, porque las etiquetas no se leerían.
/// Tocarla abre el diagrama en grande con las etiquetas de sus partes; la X
/// de la esquina la cierra.
class DiagramCard extends StatelessWidget {
  /// Crea la tarjeta.
  const DiagramCard({super.key, required this.topic, required this.width, required this.onClose});

  /// Tema del diagrama.
  final DiagramTopic topic;

  /// Ancho de la tarjeta; el alto se calcula con [heightRatio].
  final double width;

  /// Acción al pulsar la X para cerrarla.
  final VoidCallback onClose;

  /// Proporción alto/ancho: el dibujo en 4:3 más el título y los márgenes.
  static const double heightRatio = 0.92;

  static const double _padding = 10;
  static const double _closeButtonSize = 34;

  /// Nombre del tema en el idioma de la interfaz.
  static String topicName(DiagramTopic topic, AppLocalizations l10n) => switch (topic) {
    DiagramTopic.plantParts => l10n.diagramPlantParts,
    DiagramTopic.waterCycle => l10n.diagramWaterCycle,
    DiagramTopic.insectParts => l10n.diagramInsectParts,
    DiagramTopic.butterflyLifeCycle => l10n.diagramButterflyLifeCycle,
    DiagramTopic.birdParts => l10n.diagramBirdParts,
    DiagramTopic.dayAndNight => l10n.diagramDayAndNight,
  };

  Future<void> _showEnlarged(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) => _EnlargedDiagram(topic: topic),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = topicName(topic, l10n);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: SizedBox(
        width: width,
        height: width * heightRatio,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: l10n.semanticsDiagram(name),
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => _showEnlarged(context),
                  child: Container(
                    padding: const EdgeInsets.all(_padding),
                    decoration: BoxDecoration(
                      color: Palette.bubble,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Palette.eyelidShade, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: Palette.ink.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(child: DiagramArtwork(topic: topic)),
                        ),
                        const SizedBox(height: 4),
                        // Se reduce para caber en vez de cortarse («Partes de una pla…»).
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            name,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Palette.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // La X sobresale de la esquina para que se vea que es aparte del dibujo.
            Positioned(
              top: -_closeButtonSize / 3,
              right: -_closeButtonSize / 3,
              child: _CloseButton(size: _closeButtonSize, tooltip: l10n.semanticsCloseDiagram, onPressed: onClose),
            ),
          ],
        ),
      ),
    );
  }
}

/// Diagrama a casi toda la pantalla, con las etiquetas de sus partes.
class _EnlargedDiagram extends StatelessWidget {
  const _EnlargedDiagram({required this.topic});

  final DiagramTopic topic;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Dialog(
      backgroundColor: Palette.cream,
      insetPadding: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    DiagramCard.topicName(topic, l10n),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.ink),
                  ),
                ),
                _CloseButton(size: 40, tooltip: l10n.semanticsCloseDiagram, onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 12),
            DiagramArtwork(topic: topic, showLabels: true),
          ],
        ),
      ),
    );
  }
}

/// Botón redondo con una X.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.size, required this.tooltip, required this.onPressed});

  final double size;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Palette.bubble,
              shape: BoxShape.circle,
              border: Border.all(color: Palette.ink, width: 2),
            ),
            child: Icon(Icons.close_rounded, size: size * 0.6, color: Palette.ink),
          ),
        ),
      ),
    );
  }
}

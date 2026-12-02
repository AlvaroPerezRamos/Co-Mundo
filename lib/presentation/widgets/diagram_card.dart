/// Tarjeta que enseña el diagrama que ha pedido el modelo.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/diagram_topic.dart';
import '../../l10n/app_localizations.dart';

/// Diagrama de un tema de [DiagramTopic], con su título.
///
/// Por ahora cada tema se representa con un icono y su nombre: los dibujos
/// definitivos son la tarea 5.2 (biblioteca de diagramas) y sustituirán al
/// icono dentro de esta misma tarjeta. Tocarla la cierra.
class DiagramCard extends StatelessWidget {
  /// Crea la tarjeta.
  const DiagramCard({super.key, required this.topic, required this.width, required this.onClose});

  /// Tema del diagrama.
  final DiagramTopic topic;

  /// Ancho de la tarjeta; el alto se calcula a partir de él.
  final double width;

  /// Acción al tocar la tarjeta para cerrarla.
  final VoidCallback onClose;

  /// Proporción alto/ancho de la tarjeta.
  static const double heightRatio = 0.72;

  /// Nombre del tema en el idioma de la interfaz.
  static String topicName(DiagramTopic topic, AppLocalizations l10n) => switch (topic) {
    DiagramTopic.plantParts => l10n.diagramPlantParts,
    DiagramTopic.waterCycle => l10n.diagramWaterCycle,
    DiagramTopic.insectParts => l10n.diagramInsectParts,
    DiagramTopic.butterflyLifeCycle => l10n.diagramButterflyLifeCycle,
    DiagramTopic.birdParts => l10n.diagramBirdParts,
    DiagramTopic.dayAndNight => l10n.diagramDayAndNight,
  };

  static IconData _provisionalIcon(DiagramTopic topic) => switch (topic) {
    DiagramTopic.plantParts => Icons.local_florist_rounded,
    DiagramTopic.waterCycle => Icons.water_drop_rounded,
    DiagramTopic.insectParts => Icons.bug_report_rounded,
    DiagramTopic.butterflyLifeCycle => Icons.emoji_nature_rounded,
    DiagramTopic.birdParts => Icons.flutter_dash_rounded,
    DiagramTopic.dayAndNight => Icons.brightness_4_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = topicName(topic, l10n);
    return Semantics(
      button: true,
      label: l10n.semanticsDiagram(name),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onClose,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
          child: Container(
            width: width,
            height: width * heightRatio,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Palette.bubble,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Palette.eyelidShade, width: 4),
              boxShadow: [
                BoxShadow(color: Palette.ink.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 5)),
              ],
            ),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Icon(Icons.close_rounded, size: 22, color: Palette.ink.withValues(alpha: 0.5)),
                ),
                Expanded(
                  child: FittedBox(child: Icon(_provisionalIcon(topic), color: Palette.eyelidShade)),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Palette.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

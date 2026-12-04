// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-03
// Versión: 1.0.0
// Descripción: Tarjeta del diagnóstico que lanza la prueba con fotos de la galería.

/// Tarjeta del diagnóstico que lanza la prueba con fotos de la galería.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/diagnostics/photo_benchmark.dart';
import '../../application/diagnostics/turn_trace.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/photo_benchmark_controller.dart';
import '../../state/settings_controller.dart';
import 'diagram_card.dart';

/// Lanza la prueba con fotos (tarea 6.3) y muestra su resumen y cada respuesta.
///
/// Sirve para medir la precisión con un banco de fotos sin salir a hacerlas:
/// cada foto de la galería pasa por el mismo camino que la de la cámara. El
/// acierto no se puede comprobar solo, así que cada respuesta se marca a mano
/// como correcta o incorrecta. «Copiar» deja la tabla en el portapapeles.
class PhotoBenchmarkCard extends ConsumerWidget {
  /// Crea la tarjeta.
  const PhotoBenchmarkCard({super.key});

  /// Lado de la miniatura de cada foto.
  static const double _thumbnailSide = 64;

  Future<void> _copyResults(BuildContext context, PhotoBenchmarkReport report) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: report.toTable()));
    messenger.showSnackBar(SnackBar(content: Text(l10n.toolBenchmarkCopied)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final benchmarkState = ref.watch(photoBenchmarkProvider);
    final benchmarkController = ref.read(photoBenchmarkProvider.notifier);
    final question = PhotoBenchmark.questionFor(ref.watch(settingsProvider).language);
    final report = benchmarkState.report;
    final photoCount = benchmarkState.totalPhotos;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.photoBenchmarkTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            l10n.photoBenchmarkNote(PhotoBenchmark.maxPhotos, question),
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (benchmarkState.isRunning)
                OutlinedButton(onPressed: benchmarkController.cancel, child: Text(l10n.cancel))
              else
                FilledButton.icon(
                  onPressed: benchmarkController.pickAndRun,
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(l10n.photoBenchmarkPick),
                ),
              if (!benchmarkState.isRunning && report.results.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _copyResults(context, report),
                  icon: const Icon(Icons.copy_rounded),
                  label: Text(l10n.toolBenchmarkCopy),
                ),
            ],
          ),
          if (benchmarkState.nothingPicked) ...[
            const SizedBox(height: 6),
            Text(l10n.photoBenchmarkNothingPicked, style: const TextStyle(color: Colors.black54)),
          ],
          if (benchmarkState.isRunning) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: photoCount == 0 ? null : report.results.length / photoCount,
              color: Palette.eyelidShade,
              backgroundColor: Palette.skyDeep,
            ),
            const SizedBox(height: 4),
            Text(l10n.toolBenchmarkProgress(report.results.length, photoCount)),
          ],
          if (report.results.isNotEmpty) ...[
            const Divider(height: 24),
            _SummaryRow(
              label: l10n.photoBenchmarkJudged,
              value: l10n.toolBenchmarkCountValue(report.judgedCount, report.results.length),
            ),
            _SummaryRow(
              label: l10n.toolBenchmarkAccuracy,
              value: l10n.toolBenchmarkAccuracyValue(
                report.correctCount,
                report.judgedCount,
                report.accuracyPercent.toStringAsFixed(0),
              ),
            ),
            _SummaryRow(label: l10n.photoBenchmarkHiddenFaces, value: '${report.hiddenFacesCount}'),
            _SummaryRow(
              label: l10n.photoBenchmarkDiagrams,
              value: l10n.toolBenchmarkCountValue(report.diagramCount, report.results.length),
            ),
            _SummaryRow(
              label: l10n.diagnosticsMedianPhotoPreparation,
              value: TurnTrace.formatSeconds(report.medianPhotoMilliseconds),
            ),
            _SummaryRow(
              label: l10n.diagnosticsMedianFirstToken,
              value: TurnTrace.formatSeconds(report.medianFirstTokenMilliseconds),
            ),
            _SummaryRow(
              label: l10n.diagnosticsMedianTotal,
              value: TurnTrace.formatSeconds(report.medianTotalMilliseconds),
            ),
            const SizedBox(height: 8),
            for (final (resultIndex, result) in report.results.indexed)
              _PhotoResultRow(
                photoNumber: resultIndex + 1,
                result: result,
                thumbnailSide: _thumbnailSide,
                onJudge: (verdict) => benchmarkController.judge(resultIndex, verdict),
              ),
          ],
        ],
      ),
    );
  }
}

/// Una foto de la prueba: miniatura, respuesta, tiempos y botones de valoración.
class _PhotoResultRow extends StatelessWidget {
  const _PhotoResultRow({
    required this.photoNumber,
    required this.result,
    required this.thumbnailSide,
    required this.onJudge,
  });

  final int photoNumber;
  final PhotoBenchmarkResult result;
  final double thumbnailSide;
  final void Function(PhotoVerdict verdict) onJudge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final privatePhoto = result.privatePhoto;
    final diagram = result.requestedDiagram;
    final details = [
      if (privatePhoto != null && privatePhoto.hiddenFaces > 0)
        l10n.photoBenchmarkFacesInPhoto(privatePhoto.hiddenFaces),
      if (diagram != null) '${l10n.diagnosticsTraceDiagram}: ${DiagramCard.topicName(diagram, l10n)}',
      l10n.photoBenchmarkTimes(
        TurnTrace.formatSeconds(result.photoMilliseconds),
        TurnTrace.formatSeconds(result.firstTokenMilliseconds),
        TurnTrace.formatSeconds(result.failed ? null : result.totalMilliseconds),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: privatePhoto == null
                ? SizedBox.square(dimension: thumbnailSide, child: const Icon(Icons.broken_image_rounded))
                : Image.memory(
                    privatePhoto.pngBytes,
                    width: thumbnailSide,
                    height: thumbnailSide,
                    fit: BoxFit.cover,
                    semanticLabel: l10n.photoBenchmarkPhotoNumber(photoNumber),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.photoBenchmarkPhotoNumber(photoNumber), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(result.failed ? l10n.photoBenchmarkFailed : result.answer),
                Text(details.join(' · '), style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
          if (!result.failed) ...[
            _VerdictButton(
              icon: Icons.check_circle_rounded,
              tooltip: l10n.photoBenchmarkMarkCorrect,
              selected: result.verdict == PhotoVerdict.correct,
              selectedColor: Colors.green.shade600,
              onPressed: () => onJudge(PhotoVerdict.correct),
            ),
            _VerdictButton(
              icon: Icons.cancel_rounded,
              tooltip: l10n.photoBenchmarkMarkWrong,
              selected: result.verdict == PhotoVerdict.wrong,
              selectedColor: Palette.stop,
              onPressed: () => onJudge(PhotoVerdict.wrong),
            ),
          ],
        ],
      ),
    );
  }
}

/// Botón de valoración: gris sin marcar, de color si está marcado.
class _VerdictButton extends StatelessWidget {
  const _VerdictButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.selectedColor,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: Icon(icon),
    tooltip: tooltip,
    isSelected: selected,
    color: selected ? selectedColor : Colors.black26,
    onPressed: onPressed,
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 190,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

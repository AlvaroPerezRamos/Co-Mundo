// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tarjeta del diagnóstico que lanza la prueba de herramientas.

/// Tarjeta del diagnóstico que lanza la prueba de herramientas.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/diagnostics/tool_benchmark.dart';
import '../../application/diagnostics/turn_trace.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/diagram_topic.dart';
import '../../l10n/app_localizations.dart';
import '../../state/tool_benchmark_controller.dart';
import 'diagram_card.dart';

/// Lanza la prueba de tool calling (tarea 6.3) y muestra su resumen y cada resultado.
///
/// Mide el objetivo de acierto del tool calling sin tener que hablar: lanza
/// preguntas escritas fijas y comprueba si el modelo enseña el diagrama que
/// toca. «Copiar» deja la tabla en el portapapeles para el informe.
class ToolBenchmarkCard extends ConsumerWidget {
  /// Crea la tarjeta.
  const ToolBenchmarkCard({super.key});

  String _diagramName(DiagramTopic? topic, AppLocalizations l10n) =>
      topic == null ? l10n.diagnosticsTraceNoDiagram : DiagramCard.topicName(topic, l10n);

  Future<void> _copyResults(BuildContext context, ToolBenchmarkReport report) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: report.toTable()));
    messenger.showSnackBar(SnackBar(content: Text(l10n.toolBenchmarkCopied)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final benchmarkState = ref.watch(toolBenchmarkProvider);
    final benchmarkController = ref.read(toolBenchmarkProvider.notifier);
    final report = benchmarkState.report;
    final caseCount = benchmarkState.totalCases == 0 ? 20 : benchmarkState.totalCases;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.toolBenchmarkTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(l10n.toolBenchmarkNote(caseCount), style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 10),
          // Wrap y no Row: en pantallas estrechas el botón de copiar baja
          // a la siguiente línea en vez de desbordar la tarjeta.
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (benchmarkState.isRunning)
                OutlinedButton(onPressed: benchmarkController.cancel, child: Text(l10n.cancel))
              else
                FilledButton.icon(
                  onPressed: benchmarkController.run,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l10n.toolBenchmarkRun),
                ),
              if (!benchmarkState.isRunning && report.results.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _copyResults(context, report),
                  icon: const Icon(Icons.copy_rounded),
                  label: Text(l10n.toolBenchmarkCopy),
                ),
            ],
          ),
          if (benchmarkState.isRunning) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: report.results.length / caseCount,
              color: Palette.eyelidShade,
              backgroundColor: Palette.skyDeep,
            ),
            const SizedBox(height: 4),
            Text(l10n.toolBenchmarkProgress(report.results.length, caseCount)),
          ],
          if (report.results.isNotEmpty) ...[
            const Divider(height: 24),
            _SummaryRow(
              label: l10n.toolBenchmarkAccuracy,
              value: l10n.toolBenchmarkAccuracyValue(
                report.correctCount,
                report.results.length,
                report.accuracyPercent.toStringAsFixed(0),
              ),
            ),
            _SummaryRow(
              label: l10n.toolBenchmarkDiagramWhenExpected,
              value: l10n.toolBenchmarkCountValue(report.correctDiagramCount, report.expectedDiagramCount),
            ),
            _SummaryRow(
              label: l10n.toolBenchmarkDiagramWhenNotExpected,
              value: l10n.toolBenchmarkCountValue(report.unexpectedDiagramCount, report.noDiagramExpectedCount),
            ),
            _SummaryRow(
              label: l10n.toolBenchmarkMedianDiagram,
              value: TurnTrace.formatSeconds(report.medianDiagramMilliseconds),
            ),
            _SummaryRow(
              label: l10n.diagnosticsMedianFirstToken,
              value: TurnTrace.formatSeconds(report.medianFirstTokenMilliseconds),
            ),
            const SizedBox(height: 8),
            for (final result in report.results)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      result.isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                      color: result.isCorrect ? Colors.green.shade600 : Palette.stop,
                      size: 20,
                      semanticLabel: result.isCorrect ? l10n.yes : l10n.no,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(result.benchmarkCase.question, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                            result.modelFailed
                                ? l10n.toolBenchmarkModelError
                                : l10n.toolBenchmarkExpectedGot(
                                    _diagramName(result.benchmarkCase.expectedDiagram, l10n),
                                    _diagramName(result.requestedDiagram, l10n),
                                  ),
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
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

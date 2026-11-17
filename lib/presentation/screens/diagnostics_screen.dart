/// Diagnóstico para el adulto: qué se oyó, qué recibió el modelo, qué se dijo y cuánto tardó.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/diagnostics/turn_trace.dart';
import '../../core/theme/app_theme.dart';
import '../../state/buddy_controller.dart';
import '../../state/diagnostics_controller.dart';
import '../../state/providers.dart';

/// Muestra el estado de los componentes y las trazas de los últimos turnos.
///
/// Los datos solo viven en memoria y se pierden al cerrar la app.
class DiagnosticsScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  final TextEditingController _questionController = TextEditingController();

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  void _sendTypedQuestion() {
    final question = _questionController.text;
    _questionController.clear();
    FocusScope.of(context).unfocus();
    ref.read(buddyProvider.notifier).askTyped(question);
  }

  @override
  Widget build(BuildContext context) {
    final traces = ref.watch(diagnosticsProvider);
    final diagnosticsController = ref.read(diagnosticsProvider.notifier);
    final buddyState = ref.watch(buddyProvider);
    final languageModel = ref.read(languageModelProvider);
    final speechSynthesizer = ref.read(speechSynthesizerProvider);
    final speechRecognizer = ref.read(speechRecognizerProvider);
    final latestText = buddyState.answer.isNotEmpty ? buddyState.answer : buddyState.characterLine;

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        title: const Text('Diagnóstico', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'Borrar trazas',
            onPressed: diagnosticsController.clear,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Card(
            children: [
              _KeyValueRow(label: 'Modelo', value: languageModel.description),
              _KeyValueRow(label: 'Voz', value: speechSynthesizer.description),
              _KeyValueRow(label: 'Oído', value: speechRecognizer.description),
              _KeyValueRow(label: 'Foto actual', value: buddyState.photo == null ? 'no hay foto' : 'sí'),
              _KeyValueRow(label: 'Contexto ocupado', value: '${languageModel.usedContextTokens ?? 0} tokens'),
              const Divider(),
              for (final summaryEntry in diagnosticsController.latencySummary().entries)
                _KeyValueRow(label: summaryEntry.key, value: summaryEntry.value),
            ],
          ),
          const SizedBox(height: 12),
          _Card(
            children: [
              const Text('Probar con texto (mismo camino que la voz)', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      decoration: const InputDecoration(hintText: '¿Qué es esto?', border: OutlineInputBorder()),
                      onSubmitted: (_) => _sendTypedQuestion(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _sendTypedQuestion, child: const Icon(Icons.send_rounded)),
                ],
              ),
              if (latestText.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(latestText, style: const TextStyle(fontSize: 16)),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (traces.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Aún no hay turnos. Haz una foto o pregunta algo.', textAlign: TextAlign.center),
            ),
          for (final trace in traces) _TraceTile(trace),
          const SizedBox(height: 16),
          const Text(
            'Estos datos viven solo en la memoria del móvil y se borran al cerrar la app.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 160, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
            Expanded(child: Text(value)),
          ],
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );
}

class _TraceTile extends StatelessWidget {
  const _TraceTile(this.trace);

  final TurnTrace trace;

  String get _startTime {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    final start = trace.startedAt;
    return '${twoDigits(start.hour)}:${twoDigits(start.minute)}:${twoDigits(start.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: ExpansionTile(
        title: Text(
          '$_startTime · ${trace.kind.label} · ${trace.outcome}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          'reacción ${TurnTrace.formatSeconds(trace.reactionMilliseconds)} · '
          '1.ª palabra ${TurnTrace.formatSeconds(trace.firstAnswerSoundMilliseconds)} · '
          'total ${TurnTrace.formatSeconds(trace.totalMilliseconds)}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _KeyValueRow(label: 'Oído por', value: trace.hearingMethod),
          _KeyValueRow(label: 'Texto listo', value: TurnTrace.formatSeconds(trace.transcriptMilliseconds)),
          _KeyValueRow(label: 'Primer token', value: TurnTrace.formatSeconds(trace.firstTokenMilliseconds)),
          _KeyValueRow(label: 'Lo que oyó', value: trace.transcript.isEmpty ? '–' : '«${trace.transcript}»'),
          _KeyValueRow(label: 'Foto enviada', value: trace.imageSent ? 'sí' : 'no'),
          _KeyValueRow(label: 'Conversación nueva', value: trace.startedNewConversation ? 'sí' : 'no'),
          _KeyValueRow(label: 'Contexto antes', value: '${trace.contextTokensBefore ?? '–'} tokens'),
          _KeyValueRow(label: 'Prompt al modelo', value: trace.prompt),
          _KeyValueRow(label: 'Respuesta del modelo', value: trace.rawAnswer),
          _KeyValueRow(label: 'Dicho al niño', value: trace.spokenAnswer),
          if (trace.blockedSentences.isNotEmpty)
            _KeyValueRow(label: 'Bloqueado', value: trace.blockedSentences.join('\n')),
        ],
      ),
    );
  }
}

/// Diagnóstico para el adulto: qué se oyó, qué recibió el modelo, qué se dijo y cuánto tardó.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/diagnostics/turn_trace.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/engine_settings.dart';
import '../../state/buddy_controller.dart';
import '../../state/buddy_state.dart';
import '../../state/diagnostics_controller.dart';
import '../../state/providers.dart';
import '../../state/settings_controller.dart';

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
          _EngineCard(isReloading: buddyState.phase == BuddyPhase.waking),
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

/// Elección de dónde se ejecuta el modelo, para medir qué va mejor en el móvil.
///
/// Cada cambio recarga el modelo (unos segundos) y vuelve a enviarle la foto.
/// Conviene borrar las trazas antes de medir otra combinación, para que las
/// medianas no mezclen configuraciones.
class _EngineCard extends ConsumerWidget {
  const _EngineCard({required this.isReloading});

  /// Si el modelo se está cargando ahora mismo.
  final bool isReloading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engineSettings = ref.watch(settingsProvider.select((settings) => settings.engineSettings));
    final settingsController = ref.read(settingsProvider.notifier);

    void changeEngine(EngineSettings Function(EngineSettings current) change) {
      if (isReloading) return;
      settingsController.update((settings) => settings.copyWith(engineSettings: change(settings.engineSettings)));
    }

    SegmentedButton<ComputeUnit> unitSelector({
      required ComputeUnit selected,
      required void Function(ComputeUnit unit) onSelected,
    }) => SegmentedButton<ComputeUnit>(
      segments: [for (final unit in ComputeUnit.values) ButtonSegment(value: unit, label: Text(unit.label))],
      selected: {selected},
      onSelectionChanged: isReloading ? null : (selection) => onSelected(selection.single),
    );

    return _Card(
      children: [
        const Text('Motor del modelo', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text(
          'Cada cambio recarga el modelo y vuelve a enviarle la foto. '
          'Borra las trazas antes de medir otra combinación.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 12),
        const Text('Texto'),
        const SizedBox(height: 4),
        unitSelector(
          selected: engineSettings.textUnit,
          onSelected: (unit) => changeEngine((current) => current.copyWith(textUnit: unit)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Precisión completa (fp32)'),
          subtitle: const Text('Solo GPU. Evita el texto corrupto en algunas GPU; carga más lento y usa más memoria.'),
          value: engineSettings.fullPrecision,
          onChanged: isReloading || engineSettings.textUnit != ComputeUnit.gpu
              ? null
              : (enabled) => changeEngine((current) => current.copyWith(fullPrecision: enabled)),
        ),
        const Text('Foto'),
        const SizedBox(height: 4),
        unitSelector(
          selected: engineSettings.visionUnit,
          onSelected: (unit) => changeEngine((current) => current.copyWith(visionUnit: unit)),
        ),
        if (isReloading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          const SizedBox(height: 4),
          const Text('Cargando el modelo…'),
        ],
      ],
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
        SizedBox(
          width: 160,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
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
          _KeyValueRow(label: 'Motor', value: trace.engine.isEmpty ? '–' : trace.engine),
          if (trace.kind == TurnKind.photo)
            _KeyValueRow(label: 'Caras ocultas', value: trace.facesHidden.isEmpty ? '–' : trace.facesHidden),
          _KeyValueRow(label: 'Oído por', value: trace.hearingMethod),
          _KeyValueRow(label: 'Texto listo', value: TurnTrace.formatSeconds(trace.transcriptMilliseconds)),
          _KeyValueRow(label: 'Espera a la foto', value: TurnTrace.formatSeconds(trace.photoWaitMilliseconds)),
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

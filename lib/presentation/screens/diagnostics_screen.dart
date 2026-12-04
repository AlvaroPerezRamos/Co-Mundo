// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Diagnóstico para el adulto: qué se oyó, qué recibió el modelo, qué se dijo y cuánto tardó.

/// Diagnóstico para el adulto: qué se oyó, qué recibió el modelo, qué se dijo y cuánto tardó.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/diagnostics/turn_trace.dart';
import '../../application/listening/hearing_strategy.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/engine_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../state/buddy_controller.dart';
import '../../state/buddy_state.dart';
import '../../state/diagnostics_controller.dart';
import '../../state/providers.dart';
import '../../state/settings_controller.dart';
import '../widgets/diagram_card.dart';
import '../widgets/photo_benchmark_card.dart';
import '../widgets/tool_benchmark_card.dart';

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
    final l10n = AppLocalizations.of(context);
    final traces = ref.watch(diagnosticsProvider);
    final diagnosticsController = ref.read(diagnosticsProvider.notifier);
    final buddyState = ref.watch(buddyProvider);
    final languageModel = ref.read(languageModelProvider);
    final speechSynthesizer = ref.read(speechSynthesizerProvider);
    final speechRecognizer = ref.read(speechRecognizerProvider);
    final latestText = buddyState.answer.isNotEmpty ? buddyState.answer : buddyState.characterLine;
    final latency = diagnosticsController.latencySummary();

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        title: Text(l10n.diagnosticsTitle, style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: l10n.diagnosticsClearTraces,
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
              _KeyValueRow(label: l10n.diagnosticsModel, value: languageModel.description),
              _KeyValueRow(label: l10n.diagnosticsVoice, value: speechSynthesizer.description),
              _KeyValueRow(label: l10n.diagnosticsHearing, value: speechRecognizer.description),
              _KeyValueRow(
                label: l10n.diagnosticsCurrentPhoto,
                value: buddyState.photo == null ? l10n.diagnosticsNoPhoto : l10n.yes,
              ),
              _KeyValueRow(
                label: l10n.diagnosticsContextUsed,
                value: l10n.diagnosticsTokens('${languageModel.usedContextTokens ?? 0}'),
              ),
              const Divider(),
              _KeyValueRow(label: l10n.diagnosticsTurns, value: '${latency.turns}'),
              _KeyValueRow(label: l10n.diagnosticsMedianReaction, value: TurnTrace.formatSeconds(latency.reaction)),
              _KeyValueRow(label: l10n.diagnosticsMedianTranscript, value: TurnTrace.formatSeconds(latency.transcript)),
              _KeyValueRow(label: l10n.diagnosticsMedianFirstToken, value: TurnTrace.formatSeconds(latency.firstToken)),
              _KeyValueRow(label: l10n.diagnosticsMedianFirstWord, value: TurnTrace.formatSeconds(latency.firstWord)),
              _KeyValueRow(label: l10n.diagnosticsMedianTotal, value: TurnTrace.formatSeconds(latency.total)),
              _KeyValueRow(
                label: l10n.diagnosticsMedianPhotoPreparation,
                value: TurnTrace.formatSeconds(latency.photoPreparation),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _EngineCard(isReloading: buddyState.phase == BuddyPhase.waking),
          const SizedBox(height: 12),
          _Card(
            children: [
              Text(l10n.diagnosticsTypedTestTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      decoration: InputDecoration(
                        hintText: l10n.diagnosticsTypedTestHint,
                        border: const OutlineInputBorder(),
                      ),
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
          const ToolBenchmarkCard(),
          const SizedBox(height: 12),
          const PhotoBenchmarkCard(),
          const SizedBox(height: 12),
          if (traces.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.diagnosticsNoTurns, textAlign: TextAlign.center),
            ),
          for (final trace in traces) _TraceTile(trace),
          const SizedBox(height: 16),
          Text(
            l10n.diagnosticsMemoryNote,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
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
    final l10n = AppLocalizations.of(context);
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
        Text(l10n.diagnosticsEngineTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(l10n.diagnosticsEngineNote, style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        Text(l10n.diagnosticsEngineText),
        const SizedBox(height: 4),
        unitSelector(
          selected: engineSettings.textUnit,
          onSelected: (unit) => changeEngine((current) => current.copyWith(textUnit: unit)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.diagnosticsFullPrecisionTitle),
          subtitle: Text(l10n.diagnosticsFullPrecisionSubtitle),
          value: engineSettings.fullPrecision,
          onChanged: isReloading || engineSettings.textUnit != ComputeUnit.gpu
              ? null
              : (enabled) => changeEngine((current) => current.copyWith(fullPrecision: enabled)),
        ),
        Text(l10n.diagnosticsEnginePhoto),
        const SizedBox(height: 4),
        unitSelector(
          selected: engineSettings.visionUnit,
          onSelected: (unit) => changeEngine((current) => current.copyWith(visionUnit: unit)),
        ),
        if (isReloading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          const SizedBox(height: 4),
          Text(l10n.diagnosticsLoadingModel),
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
    final l10n = AppLocalizations.of(context);
    String yesNo(bool value) => value ? l10n.yes : l10n.no;
    final engine = trace.engine;
    final hearingMethod = trace.hearingMethod;
    final facesHidden = trace.facesHidden;
    final diagram = trace.diagram;
    return Card(
      color: Colors.white,
      child: ExpansionTile(
        title: Text(
          '$_startTime · ${_turnKindName(trace.kind, l10n)} · ${_turnOutcomeName(trace.outcome, l10n)}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          l10n.diagnosticsTraceTimes(
            TurnTrace.formatSeconds(trace.reactionMilliseconds),
            TurnTrace.formatSeconds(trace.firstAnswerSoundMilliseconds),
            TurnTrace.formatSeconds(trace.totalMilliseconds),
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _KeyValueRow(
            label: l10n.diagnosticsTraceEngine,
            value: engine == null
                ? l10n.notAvailable
                : l10n.diagnosticsEngineSummary(engine.textEngineLabel, engine.visionUnit.label),
          ),
          if (trace.kind == TurnKind.photo)
            _KeyValueRow(
              label: l10n.diagnosticsTraceFacesHidden,
              value: trace.faceDetectionFailed
                  ? l10n.diagnosticsTraceDetectorError
                  : (facesHidden == null ? l10n.notAvailable : '$facesHidden'),
            ),
          if (trace.kind != TurnKind.photo)
            _KeyValueRow(
              label: l10n.diagnosticsTraceDiagram,
              value: diagram == null ? l10n.diagnosticsTraceNoDiagram : DiagramCard.topicName(diagram, l10n),
            ),
          _KeyValueRow(
            label: l10n.diagnosticsTraceHeardBy,
            value: hearingMethod == null ? l10n.notAvailable : _hearingMethodName(hearingMethod, l10n),
          ),
          _KeyValueRow(
            label: l10n.diagnosticsTraceTranscriptReady,
            value: TurnTrace.formatSeconds(trace.transcriptMilliseconds),
          ),
          _KeyValueRow(
            label: l10n.diagnosticsTracePhotoWait,
            value: TurnTrace.formatSeconds(trace.photoWaitMilliseconds),
          ),
          _KeyValueRow(
            label: l10n.diagnosticsTraceFirstToken,
            value: TurnTrace.formatSeconds(trace.firstTokenMilliseconds),
          ),
          _KeyValueRow(
            label: l10n.diagnosticsTraceTranscript,
            value: trace.transcript.isEmpty ? l10n.notAvailable : '"${trace.transcript}"',
          ),
          _KeyValueRow(label: l10n.diagnosticsTraceImageSent, value: yesNo(trace.imageSent)),
          _KeyValueRow(label: l10n.diagnosticsTraceNewConversation, value: yesNo(trace.startedNewConversation)),
          _KeyValueRow(
            label: l10n.diagnosticsTraceContextBefore,
            value: l10n.diagnosticsTokens('${trace.contextTokensBefore ?? l10n.notAvailable}'),
          ),
          _KeyValueRow(label: l10n.diagnosticsTracePrompt, value: trace.prompt),
          _KeyValueRow(label: l10n.diagnosticsTraceRawAnswer, value: trace.rawAnswer),
          _KeyValueRow(label: l10n.diagnosticsTraceSpokenAnswer, value: trace.spokenAnswer),
          if (trace.blockedSentences.isNotEmpty)
            _KeyValueRow(label: l10n.diagnosticsTraceBlocked, value: trace.blockedSentences.join('\n')),
        ],
      ),
    );
  }

  /// Nombre del tipo de turno en el idioma de la interfaz.
  static String _turnKindName(TurnKind kind, AppLocalizations l10n) => switch (kind) {
    TurnKind.photo => l10n.turnKindPhoto,
    TurnKind.photoPreparation => l10n.turnKindPhotoPreparation,
    TurnKind.voice => l10n.turnKindVoice,
    TurnKind.typed => l10n.turnKindTyped,
  };

  /// Nombre del resultado del turno en el idioma de la interfaz.
  static String _turnOutcomeName(TurnOutcome outcome, AppLocalizations l10n) => switch (outcome) {
    TurnOutcome.inProgress => l10n.turnOutcomeInProgress,
    TurnOutcome.correct => l10n.turnOutcomeCorrect,
    TurnOutcome.interrupted => l10n.turnOutcomeInterrupted,
    TurnOutcome.modelError => l10n.turnOutcomeModelError,
    TurnOutcome.cameraError => l10n.turnOutcomeCameraError,
    TurnOutcome.pressTooShort => l10n.turnOutcomePressTooShort,
    TurnOutcome.notHeard => l10n.turnOutcomeNotHeard,
    TurnOutcome.photoCommand => l10n.turnOutcomePhotoCommand,
    TurnOutcome.cancelled => l10n.turnOutcomeCancelled,
  };

  /// Nombre del método de escucha en el idioma de la interfaz.
  static String _hearingMethodName(HearingMethod method, AppLocalizations l10n) => switch (method) {
    HearingMethod.onDeviceRecognizer => l10n.hearingMethodOnDevice,
    HearingMethod.audioToModel => l10n.hearingMethodAudio,
    HearingMethod.typedText => l10n.hearingMethodTyped,
  };
}

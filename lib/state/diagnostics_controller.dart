/// Registro de turnos para la pantalla de diagnóstico.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/diagnostics/turn_trace.dart';

/// Guarda en memoria las trazas de los últimos turnos.
class DiagnosticsController extends Notifier<List<TurnTrace>> {
  static const int _maximumTraces = 30;

  @override
  List<TurnTrace> build() => const [];

  /// Empieza a registrar un turno nuevo y lo devuelve para ir rellenándolo.
  TurnTrace begin({required TurnKind kind, required String hearingMethod}) {
    final trace = TurnTrace(kind: kind, hearingMethod: hearingMethod);
    final updatedTraces = [trace, ...state];
    state = updatedTraces.length > _maximumTraces ? updatedTraces.sublist(0, _maximumTraces) : updatedTraces;
    return trace;
  }

  /// Notifica que alguna traza ya registrada ha cambiado.
  void refresh() => state = [...state];

  /// Borra todas las trazas.
  void clear() => state = const [];

  /// Medianas de los tiempos de los turnos de pregunta completados y del
  /// procesado de las fotos.
  Map<String, String> latencySummary() {
    final completedQuestions = state
        .where(
          (trace) => trace.totalMilliseconds != null && (trace.kind == TurnKind.voice || trace.kind == TurnKind.typed),
        )
        .toList();
    final completedPhotoPreparations = state
        .where((trace) => trace.totalMilliseconds != null && trace.kind == TurnKind.photoPreparation)
        .toList();
    String median(Iterable<int?> values) {
      final sortedValues = values.whereType<int>().toList()..sort();
      if (sortedValues.isEmpty) return '–';
      return TurnTrace.formatSeconds(sortedValues[sortedValues.length ~/ 2]);
    }

    return {
      'Turnos': '${completedQuestions.length}',
      'Reacción (mediana)': median(completedQuestions.map((trace) => trace.reactionMilliseconds)),
      'Texto listo (mediana)': median(completedQuestions.map((trace) => trace.transcriptMilliseconds)),
      'Primer token (mediana)': median(completedQuestions.map((trace) => trace.firstTokenMilliseconds)),
      'Primera palabra (mediana)': median(completedQuestions.map((trace) => trace.firstAnswerSoundMilliseconds)),
      'Total (mediana)': median(completedQuestions.map((trace) => trace.totalMilliseconds)),
      'Foto al modelo (mediana)': median(completedPhotoPreparations.map((trace) => trace.totalMilliseconds)),
    };
  }
}

/// Trazas de diagnóstico.
final diagnosticsProvider = NotifierProvider<DiagnosticsController, List<TurnTrace>>(DiagnosticsController.new);

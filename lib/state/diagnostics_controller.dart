// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Registro de turnos para la pantalla de diagnóstico.

/// Registro de turnos para la pantalla de diagnóstico.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/diagnostics/turn_trace.dart';
import '../application/listening/hearing_strategy.dart';
import 'settings_controller.dart';

/// Medianas de los tiempos, en milisegundos (nulas si no hay datos).
typedef LatencySummary = ({
  int turns,
  int? reaction,
  int? transcript,
  int? firstToken,
  int? firstWord,
  int? total,
  int? photoPreparation,
});

/// Guarda en memoria las trazas de los últimos turnos.
class DiagnosticsController extends Notifier<List<TurnTrace>> {
  static const int _maximumTraces = 30;

  /// Turnos terminados que ya se han escrito en el log, para no repetirlos.
  final Set<TurnTrace> _loggedTraces = Set.identity();

  @override
  List<TurnTrace> build() => const [];

  /// Empieza a registrar un turno nuevo y lo devuelve para ir rellenándolo.
  TurnTrace begin({required TurnKind kind, HearingMethod? hearingMethod}) {
    final settings = ref.read(settingsProvider);
    final trace = TurnTrace(kind: kind, hearingMethod: hearingMethod)
      ..languageTag = settings.language.localeTag
      ..childAge = settings.effectiveChildAge;
    final updatedTraces = [trace, ...state];
    state = updatedTraces.length > _maximumTraces ? updatedTraces.sublist(0, _maximumTraces) : updatedTraces;
    return trace;
  }

  /// Notifica que alguna traza ya registrada ha cambiado y escribe en el log
  /// los turnos que acaban de terminar.
  void refresh() {
    _logFinishedTraces();
    state = [...state];
  }

  /// Escribe en el log cada turno terminado (ver [TurnTrace.toLogLines]).
  ///
  /// Solo fuera de *release*: el log incluye lo que dijo el niño y no debe
  /// llegar al registro del sistema en la app instalada.
  void _logFinishedTraces() {
    if (kReleaseMode) return;
    for (final trace in state.reversed) {
      if (trace.outcome == TurnOutcome.inProgress || !_loggedTraces.add(trace)) continue;
      trace.toLogLines().forEach(debugPrint);
    }
  }

  /// Borra todas las trazas.
  void clear() {
    _loggedTraces.clear();
    state = const [];
  }

  /// Medianas de los tiempos de los turnos de pregunta completados y del
  /// procesado de las fotos.
  LatencySummary latencySummary() {
    final completedQuestions = state
        .where(
          (trace) => trace.totalMilliseconds != null && (trace.kind == TurnKind.voice || trace.kind == TurnKind.typed),
        )
        .toList();
    final completedPhotoPreparations = state
        .where((trace) => trace.totalMilliseconds != null && trace.kind == TurnKind.photoPreparation)
        .toList();
    int? median(Iterable<int?> values) {
      final sortedValues = values.whereType<int>().toList()..sort();
      return sortedValues.isEmpty ? null : sortedValues[sortedValues.length ~/ 2];
    }

    return (
      turns: completedQuestions.length,
      reaction: median(completedQuestions.map((trace) => trace.reactionMilliseconds)),
      transcript: median(completedQuestions.map((trace) => trace.transcriptMilliseconds)),
      firstToken: median(completedQuestions.map((trace) => trace.firstTokenMilliseconds)),
      firstWord: median(completedQuestions.map((trace) => trace.firstAnswerSoundMilliseconds)),
      total: median(completedQuestions.map((trace) => trace.totalMilliseconds)),
      photoPreparation: median(completedPhotoPreparations.map((trace) => trace.totalMilliseconds)),
    );
  }
}

/// Trazas de diagnóstico.
final diagnosticsProvider = NotifierProvider<DiagnosticsController, List<TurnTrace>>(DiagnosticsController.new);

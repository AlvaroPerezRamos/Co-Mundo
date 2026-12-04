// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Estado de la prueba de herramientas del diagnóstico.

/// Estado de la prueba de herramientas del diagnóstico.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/diagnostics/tool_benchmark.dart';
import 'providers.dart';
import 'settings_controller.dart';

/// Estado de la prueba de herramientas.
final class ToolBenchmarkState {
  /// Crea el estado.
  const ToolBenchmarkState({this.isRunning = false, this.totalCases = 0, this.results = const []});

  /// Si la prueba está en marcha.
  final bool isRunning;

  /// Preguntas de la prueba en curso o de la última.
  final int totalCases;

  /// Resultados obtenidos hasta ahora.
  final List<ToolBenchmarkResult> results;

  /// Resumen de los resultados obtenidos hasta ahora.
  ToolBenchmarkReport get report => ToolBenchmarkReport(results);
}

/// Lanza y cancela la prueba de herramientas.
class ToolBenchmarkController extends Notifier<ToolBenchmarkState> {
  bool _cancelRequested = false;

  @override
  ToolBenchmarkState build() => const ToolBenchmarkState();

  /// Lanza las preguntas del idioma y la edad actuales.
  ///
  /// Antes cierra la conversación del niño (y cancela el procesado de la foto),
  /// porque la prueba usa el mismo modelo con conversaciones propias. La
  /// siguiente pregunta del niño vuelve a abrirla con su foto.
  Future<void> run() async {
    if (state.isRunning) return;
    final settings = ref.read(settingsProvider);
    final cases = ToolBenchmarkCases.forLanguage(settings.language);
    _cancelRequested = false;
    state = ToolBenchmarkState(isRunning: true, totalCases: cases.length);
    await ref.read(conversationServiceProvider).restartKeepingPhoto();
    await ToolBenchmark(languageModel: ref.read(languageModelProvider)).run(
      cases: cases,
      language: settings.language,
      childAge: settings.effectiveChildAge,
      isCancelled: () => _cancelRequested || !ref.mounted,
      onResult: (result) {
        if (!ref.mounted) return;
        state = ToolBenchmarkState(isRunning: true, totalCases: cases.length, results: [...state.results, result]);
      },
    );
    if (!ref.mounted) return;
    state = ToolBenchmarkState(totalCases: cases.length, results: state.results);
  }

  /// Detiene la prueba: corta la pregunta en curso y no lanza más.
  void cancel() {
    _cancelRequested = true;
    unawaited(ref.read(languageModelProvider).stopGeneration());
  }
}

/// Prueba de herramientas del diagnóstico.
final toolBenchmarkProvider = NotifierProvider<ToolBenchmarkController, ToolBenchmarkState>(
  ToolBenchmarkController.new,
);

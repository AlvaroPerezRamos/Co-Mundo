// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tests de la prueba automática del tool calling del diagnóstico.

import 'package:co_mundo/application/diagnostics/tool_benchmark.dart';
import 'package:co_mundo/core/language/app_language.dart';
import 'package:co_mundo/domain/models/child_age.dart';
import 'package:co_mundo/domain/models/diagram_topic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  late FakeLanguageModel languageModel;
  late ToolBenchmark benchmark;

  setUp(() {
    languageModel = FakeLanguageModel()..delayBetweenWords = Duration.zero;
    benchmark = ToolBenchmark(languageModel: languageModel);
  });

  Future<ToolBenchmarkReport> run(List<ToolBenchmarkCase> cases, {bool Function()? isCancelled}) => benchmark.run(
    cases: cases,
    language: AppLanguage.spanishSpain,
    childAge: ChildAge.assumed,
    isCancelled: isCancelled,
  );

  test('cuenta aciertos, dibujos que faltan y dibujos que no tocaban', () async {
    // El modelo falso pide los diagramas en orden, uno por consulta.
    languageModel.scriptedDiagrams.addAll([DiagramTopic.plantParts, DiagramTopic.waterCycle]);
    final report = await run(const [
      ToolBenchmarkCase('planta', DiagramTopic.plantParts), // acierta
      ToolBenchmarkCase('coche', null), // enseña el ciclo del agua: falso positivo
      ToolBenchmarkCase('noche', DiagramTopic.dayAndNight), // no enseña nada: fallo
      ToolBenchmarkCase('chiste', null), // no enseña nada: acierta
    ]);

    expect(report.correctCount, 2);
    expect(report.accuracyPercent, 50);
    expect(report.correctDiagramCount, 1);
    expect(report.expectedDiagramCount, 2);
    expect(report.unexpectedDiagramCount, 1);
    expect(report.noDiagramExpectedCount, 2);
  });

  test('cada pregunta va en una conversación nueva y no deja ninguna abierta', () async {
    await run(const [ToolBenchmarkCase('uno', null), ToolBenchmarkCase('dos', null), ToolBenchmarkCase('tres', null)]);
    expect(languageModel.systemInstructions, hasLength(3));
    expect(languageModel.receivedQueries.every((query) => query.imageBytes == null), isTrue);
    expect(languageModel.hasConversation, isFalse);
  });

  test('un fallo del modelo cuenta como error y la prueba sigue', () async {
    languageModel.failNextQuery = true;
    final report = await run(const [ToolBenchmarkCase('uno', null), ToolBenchmarkCase('dos', null)]);
    expect(report.results.first.modelFailed, isTrue);
    expect(report.results.first.isCorrect, isFalse);
    expect(report.results.last.isCorrect, isTrue);
  });

  test('al cancelar no se lanzan más preguntas', () async {
    var answered = 0;
    final report = await benchmark.run(
      cases: const [ToolBenchmarkCase('uno', null), ToolBenchmarkCase('dos', null), ToolBenchmarkCase('tres', null)],
      language: AppLanguage.spanishSpain,
      childAge: ChildAge.assumed,
      onResult: (_) => answered++,
      isCancelled: () => answered >= 1,
    );
    expect(report.results, hasLength(1));
  });

  test('la tabla para el informe tiene cabecera, una fila por pregunta y el resumen', () async {
    final report = await run(const [ToolBenchmarkCase('uno', null)]);
    final lines = report.toTable().split('\n');
    expect(lines.first, startsWith('question\texpected\tgot'));
    expect(lines[1], startsWith('uno\tnone\tnone\tyes'));
    expect(lines, contains(startsWith('accuracy\t1/1')));
  });

  test('el banco de preguntas tiene 12 con dibujo (2 por tema) y 8 sin dibujo en cada idioma', () {
    for (final language in AppLanguage.values) {
      final cases = ToolBenchmarkCases.forLanguage(language);
      expect(cases, hasLength(20), reason: language.localeTag);
      for (final topic in DiagramTopic.values) {
        expect(cases.where((benchmarkCase) => benchmarkCase.expectedDiagram == topic), hasLength(2));
      }
      expect(cases.where((benchmarkCase) => benchmarkCase.expectedDiagram == null), hasLength(8));
    }
  });
}

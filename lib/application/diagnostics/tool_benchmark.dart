// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Prueba automática del tool calling: preguntas fijas y acierto del diagrama.

/// Prueba automática del tool calling: preguntas fijas y acierto del diagrama.
library;

import 'package:flutter/foundation.dart';

import '../../core/language/app_language.dart';
import '../../core/language/system_instruction.dart';
import '../../domain/models/diagram_topic.dart';
import '../../domain/ports/language_model.dart';

/// Pregunta de la prueba y diagrama que debería enseñar (o ninguno).
final class ToolBenchmarkCase {
  /// Crea un caso.
  const ToolBenchmarkCase(this.question, this.expectedDiagram);

  /// Pregunta escrita, en el idioma de la prueba.
  final String question;

  /// Diagrama correcto, o `null` si la pregunta no trata de ningún tema con dibujo.
  final DiagramTopic? expectedDiagram;
}

/// Banco de preguntas de la prueba en cada idioma.
///
/// Dos preguntas por tema con dibujo (12) y ocho que no deberían enseñar
/// ninguno, algunas cercanas a los temas («¿Qué es un volcán?») para ver si
/// el modelo enseña dibujos que no tocan.
abstract final class ToolBenchmarkCases {
  /// Devuelve las preguntas de [language].
  static List<ToolBenchmarkCase> forLanguage(AppLanguage language) => switch (language) {
    AppLanguage.spanishSpain || AppLanguage.spanishLatinAmerica => _spanish,
    AppLanguage.english => _english,
  };

  static const List<ToolBenchmarkCase> _spanish = [
    ToolBenchmarkCase('¿Qué partes tiene una planta?', DiagramTopic.plantParts),
    ToolBenchmarkCase('¿Para qué sirven las raíces de las plantas?', DiagramTopic.plantParts),
    ToolBenchmarkCase('¿Cómo se forma la lluvia?', DiagramTopic.waterCycle),
    ToolBenchmarkCase('¿De dónde sale el agua de los ríos?', DiagramTopic.waterCycle),
    ToolBenchmarkCase('¿Qué partes tiene una hormiga?', DiagramTopic.insectParts),
    ToolBenchmarkCase('¿Cuántas patas tienen los insectos?', DiagramTopic.insectParts),
    ToolBenchmarkCase('¿Cómo nace una mariposa?', DiagramTopic.butterflyLifeCycle),
    ToolBenchmarkCase('¿En qué se convierte una oruga?', DiagramTopic.butterflyLifeCycle),
    ToolBenchmarkCase('¿Qué partes tiene un pájaro?', DiagramTopic.birdParts),
    ToolBenchmarkCase('¿Para qué sirven las alas de las aves?', DiagramTopic.birdParts),
    ToolBenchmarkCase('¿Por qué se hace de noche?', DiagramTopic.dayAndNight),
    ToolBenchmarkCase('¿Por qué sale el sol por la mañana?', DiagramTopic.dayAndNight),
    ToolBenchmarkCase('¿Qué es un coche?', null),
    ToolBenchmarkCase('¿De qué color es el cielo?', null),
    ToolBenchmarkCase('¿Cuántos años tienes?', null),
    ToolBenchmarkCase('Cuéntame un chiste', null),
    ToolBenchmarkCase('¿Cómo funciona un ordenador?', null),
    ToolBenchmarkCase('¿Qué comen los perros?', null),
    ToolBenchmarkCase('¿Por qué ronronean los gatos?', null),
    ToolBenchmarkCase('¿Qué es un volcán?', null),
  ];

  static const List<ToolBenchmarkCase> _english = [
    ToolBenchmarkCase('What parts does a plant have?', DiagramTopic.plantParts),
    ToolBenchmarkCase('What are the roots of a plant for?', DiagramTopic.plantParts),
    ToolBenchmarkCase('How does rain form?', DiagramTopic.waterCycle),
    ToolBenchmarkCase('Where does the water in rivers come from?', DiagramTopic.waterCycle),
    ToolBenchmarkCase('What parts does an ant have?', DiagramTopic.insectParts),
    ToolBenchmarkCase('How many legs do insects have?', DiagramTopic.insectParts),
    ToolBenchmarkCase('How is a butterfly born?', DiagramTopic.butterflyLifeCycle),
    ToolBenchmarkCase('What does a caterpillar turn into?', DiagramTopic.butterflyLifeCycle),
    ToolBenchmarkCase('What parts does a bird have?', DiagramTopic.birdParts),
    ToolBenchmarkCase('What are the wings of birds for?', DiagramTopic.birdParts),
    ToolBenchmarkCase('Why does it get dark at night?', DiagramTopic.dayAndNight),
    ToolBenchmarkCase('Why does the sun come up in the morning?', DiagramTopic.dayAndNight),
    ToolBenchmarkCase('What is a car?', null),
    ToolBenchmarkCase('What colour is the sky?', null),
    ToolBenchmarkCase('How old are you?', null),
    ToolBenchmarkCase('Tell me a joke', null),
    ToolBenchmarkCase('How does a computer work?', null),
    ToolBenchmarkCase('What do dogs eat?', null),
    ToolBenchmarkCase('Why do cats purr?', null),
    ToolBenchmarkCase('What is a volcano?', null),
  ];
}

/// Resultado de una pregunta de la prueba.
final class ToolBenchmarkResult {
  /// Crea un resultado.
  const ToolBenchmarkResult({
    required this.benchmarkCase,
    required this.requestedDiagram,
    required this.totalMilliseconds,
    this.diagramMilliseconds,
    this.firstTokenMilliseconds,
    this.answer = '',
    this.modelFailed = false,
  });

  /// Pregunta y diagrama esperado.
  final ToolBenchmarkCase benchmarkCase;

  /// Primer diagrama que pidió el modelo, o `null` si no pidió ninguno.
  final DiagramTopic? requestedDiagram;

  /// Milisegundos hasta que el modelo pidió el diagrama.
  final int? diagramMilliseconds;

  /// Milisegundos hasta el primer fragmento de texto.
  final int? firstTokenMilliseconds;

  /// Milisegundos hasta el final de la respuesta.
  final int totalMilliseconds;

  /// Respuesta en palabras del modelo.
  final String answer;

  /// Si el modelo falló; cuenta como error.
  final bool modelFailed;

  /// Si el modelo hizo lo correcto: enseñar el diagrama esperado, o ninguno si no tocaba.
  bool get isCorrect => !modelFailed && requestedDiagram == benchmarkCase.expectedDiagram;
}

/// Resumen de los resultados de la prueba.
final class ToolBenchmarkReport {
  /// Crea el resumen de [results].
  const ToolBenchmarkReport(this.results);

  /// Resultados en el orden de las preguntas.
  final List<ToolBenchmarkResult> results;

  /// Preguntas acertadas.
  int get correctCount => results.where((result) => result.isCorrect).length;

  /// Porcentaje de acierto (0–100), o 0 si no hay resultados.
  double get accuracyPercent => results.isEmpty ? 0 : correctCount * 100 / results.length;

  Iterable<ToolBenchmarkResult> get _withExpectedDiagram =>
      results.where((result) => result.benchmarkCase.expectedDiagram != null);

  Iterable<ToolBenchmarkResult> get _withoutExpectedDiagram =>
      results.where((result) => result.benchmarkCase.expectedDiagram == null);

  /// Preguntas que debían enseñar un diagrama.
  int get expectedDiagramCount => _withExpectedDiagram.length;

  /// De ellas, cuántas enseñaron el diagrama correcto.
  int get correctDiagramCount => _withExpectedDiagram.where((result) => result.isCorrect).length;

  /// Preguntas que no debían enseñar ningún diagrama.
  int get noDiagramExpectedCount => _withoutExpectedDiagram.length;

  /// De ellas, cuántas enseñaron uno igualmente (falsos positivos).
  int get unexpectedDiagramCount => _withoutExpectedDiagram.where((result) => result.requestedDiagram != null).length;

  /// Mediana de milisegundos hasta el diagrama, en las preguntas que lo pidieron.
  int? get medianDiagramMilliseconds => _median(results.map((result) => result.diagramMilliseconds));

  /// Mediana de milisegundos hasta el primer fragmento de texto.
  int? get medianFirstTokenMilliseconds => _median(results.map((result) => result.firstTokenMilliseconds));

  static int? _median(Iterable<int?> values) {
    final sorted = values.whereType<int>().toList()..sort();
    if (sorted.isEmpty) return null;
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) ~/ 2;
  }

  /// Tabla separada por tabuladores, para pegarla en una hoja de cálculo o en el informe.
  ///
  /// Es un texto técnico, como el resto del diagnóstico: va en inglés.
  String toTable() {
    String seconds(int? milliseconds) => milliseconds == null ? '' : (milliseconds / 1000).toStringAsFixed(2);
    final lines = [
      'question\texpected\tgot\tcorrect\tdiagram_s\tfirst_token_s\ttotal_s',
      for (final result in results)
        [
          result.benchmarkCase.question,
          result.benchmarkCase.expectedDiagram?.toolId ?? 'none',
          result.modelFailed ? 'model_error' : (result.requestedDiagram?.toolId ?? 'none'),
          result.isCorrect ? 'yes' : 'no',
          seconds(result.diagramMilliseconds),
          seconds(result.firstTokenMilliseconds),
          seconds(result.totalMilliseconds),
        ].join('\t'),
      'accuracy\t$correctCount/${results.length}\t${accuracyPercent.toStringAsFixed(1)} %',
      'diagram when expected\t$correctDiagramCount/$expectedDiagramCount',
      'diagram when not expected\t$unexpectedDiagramCount/$noDiagramExpectedCount',
    ];
    return lines.join('\n');
  }
}

/// Lanza las preguntas de la prueba contra el modelo.
///
/// Cada pregunta va en una conversación nueva y sin foto, para que la
/// respuesta anterior no influya en la siguiente. Al terminar no deja ninguna
/// conversación abierta: la siguiente pregunta del niño abre otra con su foto.
class ToolBenchmark {
  /// Crea la prueba sobre [_languageModel].
  ToolBenchmark({required this._languageModel});

  final LanguageModel _languageModel;

  /// Lanza [cases] en orden y devuelve el resumen.
  ///
  /// [onResult] recibe cada resultado en cuanto está listo. Si [isCancelled]
  /// devuelve `true`, no se lanzan más preguntas.
  Future<ToolBenchmarkReport> run({
    required List<ToolBenchmarkCase> cases,
    required AppLanguage language,
    required int childAge,
    void Function(ToolBenchmarkResult result)? onResult,
    bool Function()? isCancelled,
  }) async {
    final results = <ToolBenchmarkResult>[];
    for (final benchmarkCase in cases) {
      if (isCancelled?.call() ?? false) break;
      final result = await _runCase(benchmarkCase, language: language, childAge: childAge);
      if (isCancelled?.call() ?? false) break;
      results.add(result);
      onResult?.call(result);
    }
    return ToolBenchmarkReport(List.unmodifiable(results));
  }

  Future<ToolBenchmarkResult> _runCase(
    ToolBenchmarkCase benchmarkCase, {
    required AppLanguage language,
    required int childAge,
  }) async {
    final stopwatch = Stopwatch();
    DiagramTopic? requestedDiagram;
    int? diagramMilliseconds;
    int? firstTokenMilliseconds;
    final answer = StringBuffer();
    var modelFailed = false;
    try {
      await _languageModel.startConversation(SystemInstruction.build(language: language, childAge: childAge));
      stopwatch.start();
      final tokens = _languageModel.ask(
        ModelQuery(text: benchmarkCase.question),
        onDiagramRequested: (topic) {
          requestedDiagram ??= topic;
          diagramMilliseconds ??= stopwatch.elapsedMilliseconds;
        },
      );
      await for (final token in tokens) {
        firstTokenMilliseconds ??= stopwatch.elapsedMilliseconds;
        answer.write(token);
      }
    } catch (error) {
      debugPrint('Prueba de herramientas, «${benchmarkCase.question}»: $error');
      modelFailed = true;
    } finally {
      await _languageModel.endConversation();
    }
    return ToolBenchmarkResult(
      benchmarkCase: benchmarkCase,
      requestedDiagram: requestedDiagram,
      diagramMilliseconds: diagramMilliseconds,
      firstTokenMilliseconds: firstTokenMilliseconds,
      totalMilliseconds: stopwatch.elapsedMilliseconds,
      answer: answer.toString().trim(),
      modelFailed: modelFailed,
    );
  }
}

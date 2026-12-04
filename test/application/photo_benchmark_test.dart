// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-03
// Versión: 1.0.0
// Descripción: Tests de la prueba con fotos de la galería del diagnóstico.

import 'dart:typed_data';

import 'package:co_mundo/application/diagnostics/photo_benchmark.dart';
import 'package:co_mundo/application/media/photo_privacy_filter.dart';
import 'package:co_mundo/core/language/app_language.dart';
import 'package:co_mundo/domain/models/child_age.dart';
import 'package:co_mundo/domain/models/diagram_topic.dart';
import 'package:co_mundo/domain/ports/photo_library.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  late FakeLanguageModel languageModel;
  late List<Uint8List> protectedOriginals;
  late PhotoBenchmark benchmark;

  /// Foto falsa: un byte con su número, para poder seguirla en las consultas.
  LibraryPhoto photo(int number) => LibraryPhoto(name: 'foto_$number.jpg', bytes: Uint8List.fromList([number]));

  setUp(() {
    languageModel = FakeLanguageModel()..delayBetweenWords = Duration.zero;
    protectedOriginals = [];
    benchmark = PhotoBenchmark(
      languageModel: languageModel,
      // Simula el pixelado: devuelve la foto marcada con 100 + su número y una cara oculta.
      protectPhoto: (originalBytes) async {
        protectedOriginals.add(originalBytes);
        return PrivatePhoto(pngBytes: Uint8List.fromList([100 + originalBytes.first]), hiddenFaces: 1);
      },
    );
  });

  Future<PhotoBenchmarkReport> run(List<LibraryPhoto> photos, {bool Function()? isCancelled}) => benchmark.run(
    photos: photos,
    language: AppLanguage.spanishSpain,
    childAge: ChildAge.assumed,
    isCancelled: isCancelled,
  );

  test('cada foto se protege, se envía al modelo y después se pregunta, en una conversación nueva', () async {
    languageModel.scriptedReplies.addAll(['', 'Es un gato.', '', 'Es una taza.']);
    final report = await run([photo(1), photo(2)]);

    expect(protectedOriginals.map((bytes) => bytes.first), [1, 2]);
    expect(languageModel.systemInstructions, hasLength(2));
    // Por foto: primero la foto ya pixelada, después la pregunta sin imagen.
    expect(languageModel.receivedQueries.map((query) => query.imageBytes?.first), [101, null, 102, null]);
    expect(languageModel.receivedQueries[1].text, PhotoBenchmark.questionFor(AppLanguage.spanishSpain));
    expect(report.results.map((result) => result.answer), ['Es un gato.', 'Es una taza.']);
    expect(report.hiddenFacesCount, 2);
    expect(languageModel.hasConversation, isFalse);
  });

  test('el acierto se calcula solo sobre las fotos valoradas', () async {
    final report = await run([photo(1), photo(2), photo(3)]);
    final judged = PhotoBenchmarkReport([
      report.results[0].withVerdict(PhotoVerdict.correct),
      report.results[1].withVerdict(PhotoVerdict.wrong),
      report.results[2],
    ]);
    expect(judged.judgedCount, 2);
    expect(judged.correctCount, 1);
    expect(judged.accuracyPercent, 50);
  });

  test('anota el dibujo que pide el modelo al contestar la pregunta', () async {
    // El modelo falso solo gasta un diagrama si alguien escucha
    // (`onDiagramRequested?.call(...)` no evalúa el argumento si es null): la
    // consulta de la foto no lo consume y llega a la pregunta.
    languageModel.scriptedDiagrams.add(DiagramTopic.dayAndNight);
    final report = await run([photo(1)]);
    expect(report.results.single.requestedDiagram, DiagramTopic.dayAndNight);
    expect(report.diagramCount, 1);
  });

  test('un fallo al preparar la foto cuenta como error y la prueba sigue', () async {
    final failingBenchmark = PhotoBenchmark(
      languageModel: languageModel,
      protectPhoto: (originalBytes) async {
        if (originalBytes.first == 1) throw Exception('Fallo simulado al preparar la foto');
        return PrivatePhoto(pngBytes: originalBytes, hiddenFaces: 0);
      },
    );
    final report = await failingBenchmark.run(
      photos: [photo(1), photo(2)],
      language: AppLanguage.spanishSpain,
      childAge: ChildAge.assumed,
    );
    expect(report.results.first.failed, isTrue);
    expect(report.results.first.privatePhoto, isNull);
    expect(report.results.last.failed, isFalse);
  });

  test('al cancelar no se lanzan más fotos', () async {
    var answered = 0;
    final report = await benchmark.run(
      photos: [photo(1), photo(2), photo(3)],
      language: AppLanguage.spanishSpain,
      childAge: ChildAge.assumed,
      onResult: (_) => answered++,
      isCancelled: () => answered >= 1,
    );
    expect(report.results, hasLength(1));
  });

  test('la tabla tiene cabecera, una fila por foto sin saltos de línea y el resumen', () async {
    languageModel.scriptedReplies.addAll(['', 'Es un gato.\nMaúlla.']);
    final report = await run([photo(1)]);
    final lines = PhotoBenchmarkReport([report.results.single.withVerdict(PhotoVerdict.correct)]).toTable().split('\n');
    expect(lines.first, startsWith('photo\tfaces_hidden\tdiagram\tcorrect'));
    expect(lines[1], startsWith('foto_1.jpg\t1\tnone\tyes'));
    expect(lines[1], endsWith('Es un gato. Maúlla.'));
    expect(lines, contains(startsWith('accuracy (judged)\t1/1')));
  });
}

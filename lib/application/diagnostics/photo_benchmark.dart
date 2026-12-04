// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-03
// Versión: 1.0.0
// Descripción: Prueba con fotos de la galería: respuesta del modelo y tiempos por foto.

/// Prueba con fotos de la galería: respuesta del modelo y tiempos por foto.
library;

import 'package:flutter/foundation.dart';

import '../../core/language/app_language.dart';
import '../../core/language/character_phrases.dart';
import '../../core/language/system_instruction.dart';
import '../../domain/models/diagram_topic.dart';
import '../../domain/ports/language_model.dart';
import '../../domain/ports/photo_library.dart';
import '../media/photo_privacy_filter.dart';

/// Prepara una foto de la galería igual que la de la cámara: recorte, tamaño
/// del modelo y caras pixeladas.
typedef PhotoProtector = Future<PrivatePhoto> Function(Uint8List originalBytes);

/// Valoración de una respuesta, que hace a mano quien pasa la prueba.
enum PhotoVerdict {
  /// El modelo reconoce bien lo que hay en la foto.
  correct,

  /// El modelo se equivoca o no contesta a lo que se pregunta.
  wrong,
}

/// Resultado de una foto de la prueba.
final class PhotoBenchmarkResult {
  /// Crea un resultado.
  const PhotoBenchmarkResult({
    required this.photoName,
    required this.totalMilliseconds,
    this.privatePhoto,
    this.photoMilliseconds,
    this.firstTokenMilliseconds,
    this.requestedDiagram,
    this.answer = '',
    this.failed = false,
    this.verdict,
  });

  /// Nombre del fichero elegido en la galería.
  final String photoName;

  /// Foto tal como llegó al modelo (recortada y con las caras pixeladas), o
  /// `null` si no se pudo preparar.
  final PrivatePhoto? privatePhoto;

  /// Milisegundos que tardó el modelo en procesar la foto.
  final int? photoMilliseconds;

  /// Milisegundos desde la pregunta hasta el primer fragmento de texto.
  final int? firstTokenMilliseconds;

  /// Milisegundos desde la pregunta hasta el final de la respuesta.
  final int totalMilliseconds;

  /// Diagrama que pidió el modelo, si pidió alguno.
  final DiagramTopic? requestedDiagram;

  /// Respuesta en palabras del modelo.
  final String answer;

  /// Si falló la preparación de la foto o el modelo.
  final bool failed;

  /// Valoración manual, o `null` si aún no se ha valorado.
  final PhotoVerdict? verdict;

  /// Copia del resultado con la valoración [newVerdict] (o sin valorar, si es `null`).
  PhotoBenchmarkResult withVerdict(PhotoVerdict? newVerdict) => PhotoBenchmarkResult(
    photoName: photoName,
    privatePhoto: privatePhoto,
    photoMilliseconds: photoMilliseconds,
    firstTokenMilliseconds: firstTokenMilliseconds,
    totalMilliseconds: totalMilliseconds,
    requestedDiagram: requestedDiagram,
    answer: answer,
    failed: failed,
    verdict: newVerdict,
  );
}

/// Resumen de los resultados de la prueba con fotos.
final class PhotoBenchmarkReport {
  /// Crea el resumen de [results].
  const PhotoBenchmarkReport(this.results);

  /// Resultados en el orden en que se eligieron las fotos.
  final List<PhotoBenchmarkResult> results;

  /// Fotos ya valoradas.
  int get judgedCount => results.where((result) => result.verdict != null).length;

  /// Fotos valoradas como correctas.
  int get correctCount => results.where((result) => result.verdict == PhotoVerdict.correct).length;

  /// Porcentaje de acierto sobre las fotos valoradas (0–100), o 0 si no hay ninguna.
  double get accuracyPercent => judgedCount == 0 ? 0 : correctCount * 100 / judgedCount;

  /// Caras pixeladas en todas las fotos.
  int get hiddenFacesCount => results.fold(0, (total, result) => total + (result.privatePhoto?.hiddenFaces ?? 0));

  /// Fotos en las que el modelo enseñó un dibujo.
  int get diagramCount => results.where((result) => result.requestedDiagram != null).length;

  /// Mediana de milisegundos que tarda el modelo en procesar la foto.
  int? get medianPhotoMilliseconds => _median(results.map((result) => result.photoMilliseconds));

  /// Mediana de milisegundos desde la pregunta hasta el primer fragmento de texto.
  int? get medianFirstTokenMilliseconds => _median(results.map((result) => result.firstTokenMilliseconds));

  /// Mediana de milisegundos desde la pregunta hasta el final de la respuesta.
  int? get medianTotalMilliseconds =>
      _median(results.where((result) => !result.failed).map((result) => result.totalMilliseconds));

  static int? _median(Iterable<int?> values) {
    final sorted = values.whereType<int>().toList()..sort();
    if (sorted.isEmpty) return null;
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) ~/ 2;
  }

  /// Tabla separada por tabuladores, para pegarla en una hoja de cálculo o en el informe.
  ///
  /// Es un texto técnico, como el resto del diagnóstico: va en inglés. Los
  /// saltos de línea y tabuladores de la respuesta se cambian por espacios
  /// para no romper la tabla.
  String toTable() {
    String seconds(int? milliseconds) => milliseconds == null ? '' : (milliseconds / 1000).toStringAsFixed(2);
    String verdictText(PhotoVerdict? verdict) => switch (verdict) {
      PhotoVerdict.correct => 'yes',
      PhotoVerdict.wrong => 'no',
      null => '',
    };
    final lines = [
      'photo\tfaces_hidden\tdiagram\tcorrect\tphoto_s\tfirst_token_s\ttotal_s\tanswer',
      for (final result in results)
        [
          result.photoName,
          '${result.privatePhoto?.hiddenFaces ?? ''}',
          result.failed ? 'error' : (result.requestedDiagram?.toolId ?? 'none'),
          verdictText(result.verdict),
          seconds(result.photoMilliseconds),
          seconds(result.firstTokenMilliseconds),
          result.failed ? '' : seconds(result.totalMilliseconds),
          result.answer.replaceAll(RegExp(r'[\t\r\n]+'), ' '),
        ].join('\t'),
      'accuracy (judged)\t$correctCount/$judgedCount\t${accuracyPercent.toStringAsFixed(1)} %',
      'median photo_s\t${seconds(medianPhotoMilliseconds)}',
      'median first_token_s\t${seconds(medianFirstTokenMilliseconds)}',
      'median total_s\t${seconds(medianTotalMilliseconds)}',
    ];
    return lines.join('\n');
  }
}

/// Lanza las fotos de la prueba contra el modelo.
///
/// Cada foto va en una conversación nueva y sigue el mismo camino que una foto
/// de la cámara: se prepara y se pixelan las caras, se envía al modelo con la
/// misma instrucción que en la app y después se hace la pregunta fija de
/// [questionFor]. Al terminar no deja ninguna conversación abierta.
class PhotoBenchmark {
  /// Crea la prueba sobre [_languageModel], preparando cada foto con [_protectPhoto].
  PhotoBenchmark({required this._languageModel, required this._protectPhoto});

  final LanguageModel _languageModel;
  final PhotoProtector _protectPhoto;

  /// Número máximo de fotos de una prueba.
  static const int maxPhotos = 30;

  /// Pregunta fija que se hace sobre cada foto en [language].
  static String questionFor(AppLanguage language) => switch (language) {
    AppLanguage.spanishSpain || AppLanguage.spanishLatinAmerica => '¿Qué es esto?',
    AppLanguage.english => 'What is this?',
  };

  /// Lanza [photos] en orden y devuelve el resumen.
  ///
  /// [onResult] recibe cada resultado en cuanto está listo. Si [isCancelled]
  /// devuelve `true`, no se lanzan más fotos.
  Future<PhotoBenchmarkReport> run({
    required List<LibraryPhoto> photos,
    required AppLanguage language,
    required int childAge,
    void Function(PhotoBenchmarkResult result)? onResult,
    bool Function()? isCancelled,
  }) async {
    final results = <PhotoBenchmarkResult>[];
    for (final photo in photos) {
      if (isCancelled?.call() ?? false) break;
      final result = await _runPhoto(photo, language: language, childAge: childAge);
      if (isCancelled?.call() ?? false) break;
      results.add(result);
      onResult?.call(result);
    }
    return PhotoBenchmarkReport(List.unmodifiable(results));
  }

  Future<PhotoBenchmarkResult> _runPhoto(
    LibraryPhoto photo, {
    required AppLanguage language,
    required int childAge,
  }) async {
    final stopwatch = Stopwatch();
    PrivatePhoto? privatePhoto;
    int? photoMilliseconds;
    int? firstTokenMilliseconds;
    var answerStartMilliseconds = 0;
    DiagramTopic? requestedDiagram;
    final answer = StringBuffer();
    var failed = false;
    try {
      privatePhoto = await _protectPhoto(photo.bytes);
      await _languageModel.startConversation(SystemInstruction.build(language: language, childAge: childAge));
      stopwatch.start();
      final photoQuery = ModelQuery(
        text: CharacterPhrases.forLanguage(language).photoPreparationInstruction,
        imageBytes: privatePhoto.pngBytes,
      );
      await for (final _ in _languageModel.ask(photoQuery)) {}
      photoMilliseconds = stopwatch.elapsedMilliseconds;
      answerStartMilliseconds = photoMilliseconds;
      final tokens = _languageModel.ask(
        ModelQuery(text: questionFor(language)),
        onDiagramRequested: (topic) => requestedDiagram ??= topic,
      );
      await for (final token in tokens) {
        firstTokenMilliseconds ??= stopwatch.elapsedMilliseconds - answerStartMilliseconds;
        answer.write(token);
      }
    } catch (error) {
      debugPrint('Prueba con fotos, «${photo.name}»: $error');
      failed = true;
    } finally {
      await _languageModel.endConversation();
    }
    return PhotoBenchmarkResult(
      photoName: photo.name,
      privatePhoto: privatePhoto,
      photoMilliseconds: photoMilliseconds,
      firstTokenMilliseconds: firstTokenMilliseconds,
      totalMilliseconds: stopwatch.elapsedMilliseconds - answerStartMilliseconds,
      requestedDiagram: requestedDiagram,
      answer: answer.toString().trim(),
      failed: failed,
    );
  }
}

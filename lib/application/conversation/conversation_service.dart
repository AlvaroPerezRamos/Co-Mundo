// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Caso de uso central: conversar con el modelo sobre la foto del niño.

/// Caso de uso central: conversar con el modelo sobre la foto del niño.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/config/interaction_timings.dart';
import '../../core/config/model_config.dart';
import '../../core/language/app_language.dart';
import '../../core/language/character_phrases.dart';
import '../../core/language/system_instruction.dart';
import '../../core/safety/safety_guard.dart';
import '../../core/text/answer_chunker.dart';
import '../../core/text/speech_text_cleaner.dart';
import '../../domain/models/child_question.dart';
import '../../domain/models/conversation_turn.dart';
import '../../domain/models/diagram_topic.dart';
import '../../domain/ports/language_model.dart';

/// Cómo terminó un intento de respuesta.
enum AnswerOutcome {
  /// Se respondió (aunque fuera con la alternativa prudente del filtro).
  answered,

  /// La respuesta se cortó porque el niño interrumpió o empezó otra acción.
  interrupted,

  /// El modelo falló o no devolvió nada.
  failed,
}

/// Resultado de responder a una pregunta.
final class AnswerResult {
  /// Crea un resultado.
  const AnswerResult({
    required this.outcome,
    this.visibleAnswer = '',
    this.rawAnswer = '',
    this.blockedSentences = const [],
    this.diagram,
    this.photoRequested = false,
  });

  /// Cómo terminó el intento.
  final AnswerOutcome outcome;

  /// Texto que se mostró y se dijo al niño.
  final String visibleAnswer;

  /// Respuesta completa del modelo, sin filtrar.
  final String rawAnswer;

  /// Frases bloqueadas por el filtro de seguridad.
  final List<String> blockedSentences;

  /// Diagrama que el modelo pidió enseñar durante la respuesta, si pidió alguno.
  final DiagramTopic? diagram;

  /// Si el niño pidió hacer una foto y el modelo llamó a la herramienta
  /// `take_photo`. Quien llame debe abrir la cámara al terminar de hablar.
  final bool photoRequested;
}

/// Datos del turno que se van a enviar al modelo (para el diagnóstico).
final class PreparedTurn {
  /// Crea la descripción del turno.
  const PreparedTurn({
    required this.prompt,
    required this.imageSent,
    required this.startedNewConversation,
    required this.contextTokensBefore,
    this.photoWaitMilliseconds = 0,
  });

  /// Texto exacto que recibe el modelo.
  final String prompt;

  /// Si el turno lleva la foto.
  final bool imageSent;

  /// Si se ha abierto una conversación nueva para este turno.
  final bool startedNewConversation;

  /// Tokens ocupados antes del turno.
  final int? contextTokensBefore;

  /// Milisegundos que la pregunta esperó a que el modelo terminara de procesar la foto.
  final int photoWaitMilliseconds;
}

/// Gestiona la conversación con el modelo: la foto, el contexto, el filtro de
/// seguridad y el troceado de la respuesta en fragmentos que se pueden decir.
///
/// No habla ni dibuja nada: entrega los fragmentos por callback y deja que el
/// controlador decida qué hacer con ellos. Así se puede probar sin móvil.
///
/// Reglas que aplica:
/// - La foto se envía al modelo nada más hacerla ([preparePhoto]), mientras el
///   niño piensa qué preguntar. Si no se ha podido, viaja con la primera
///   pregunta. En los dos casos se envía una sola vez por conversación.
/// - Si una generación se interrumpe, la foto se vuelve a enviar en el turno
///   siguiente, porque el motor puede haberla olvidado.
/// - Antes de que se llene el contexto (y la librería descarte la foto), abre
///   una conversación nueva con la foto y un resumen de los últimos turnos.
class ConversationService {
  /// Crea el servicio sobre el [_languageModel] indicado.
  ConversationService({required this._languageModel});

  /// Número de turnos previos que se incluyen en el resumen al rehacer la conversación.
  static const int _summaryTurnCount = 3;

  /// Fragmento que es solo el «Vale» con el que el modelo contestó a la preparación de la foto.
  static final RegExp _preparationAcknowledgementChunk = RegExp(r'^(vale|ok|okay)[.!]*$', caseSensitive: false);

  /// El mismo «Vale» al principio del texto visible.
  static final RegExp _leadingPreparationAcknowledgement = RegExp(r'^(vale|ok|okay)[.!]*\s*', caseSensitive: false);

  final LanguageModel _languageModel;
  final List<ConversationTurn> _turns = [];
  Uint8List? _photoForModel;
  bool _photoPendingForModel = false;
  bool _generationInProgress = false;
  Future<void>? _activeGeneration;
  Future<bool>? _photoPreparation;
  bool _photoPreparationCancelled = false;

  /// Si la próxima respuesta es la primera tras preparar la foto. En ese caso
  /// el modelo a veces repite el «Vale» de la preparación, y se descarta.
  bool _nextAnswerFollowsPhotoPreparation = false;
  String _conversationId = '';

  /// Turnos de la conversación actual.
  List<ConversationTurn> get turns => List.unmodifiable(_turns);

  /// Identificador de la conversación actual (para guardar recuerdos).
  String get conversationId => _conversationId;

  /// Indica si la siguiente pregunta llevará la foto.
  bool get photoPendingForModel => _photoPendingForModel;

  /// Indica si el modelo está procesando la foto ahora mismo.
  bool get isPreparingPhoto => _photoPreparation != null;

  /// Empieza un tema nuevo con una foto ya preparada para el modelo.
  Future<void> startPhotoTopic(Uint8List photoForModel) async {
    await _cancelPhotoPreparation();
    _nextAnswerFollowsPhotoPreparation = false;
    _photoForModel = photoForModel;
    _photoPendingForModel = true;
    _turns.clear();
    _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    await _languageModel.endConversation();
  }

  /// Cierra la conversación del motor conservando la foto y, si [keepTurns]
  /// es `true`, el historial.
  ///
  /// Se usa al cambiar el motor (se conserva todo) y al cambiar de idioma o de
  /// edad: la instrucción de sistema cambia y hace falta una conversación nueva,
  /// pero el niño sigue hablando de la misma foto. En ese caso conviene
  /// `keepTurns: false`: las respuestas anteriores están en otro idioma o
  /// nivel, y con el resumen el modelo las repetía en vez de adaptarse (en la
  /// prueba por edades, tras pasar de 4 a 5 años repitió la respuesta de 4).
  Future<void> restartKeepingPhoto({bool keepTurns = true}) async {
    await _cancelPhotoPreparation();
    await _languageModel.endConversation();
    _photoPendingForModel = _photoForModel != null;
    if (!keepTurns) _turns.clear();
  }

  /// Olvida la foto y la conversación (privacidad).
  Future<void> forget() async {
    await _cancelPhotoPreparation();
    _photoForModel = null;
    _photoPendingForModel = false;
    _turns.clear();
    _conversationId = '';
    await _languageModel.endConversation();
  }

  /// Envía la foto al modelo ya, sin esperar a la primera pregunta.
  ///
  /// Procesar la imagen es, con diferencia, lo más lento de un turno. Si se
  /// hace mientras el niño decide qué preguntar, la primera respuesta solo
  /// tiene que procesar la pregunta. La respuesta del modelo a este paso se
  /// descarta y no cuenta como turno.
  ///
  /// [interrupt] no la detiene: el niño que pulsa la oreja mientras tanto
  /// solo hace que su pregunta espere a que termine. Sí la cancelan una foto
  /// nueva, el cambio de idioma y el borrado del historial.
  ///
  /// Devuelve `true` si el modelo ha procesado la foto.
  Future<bool> preparePhoto({required AppLanguage language, required int childAge}) {
    final preparationInProgress = _photoPreparation;
    if (preparationInProgress != null) return preparationInProgress;
    final photo = _photoForModel;
    if (photo == null || !_photoPendingForModel) return Future.value(false);
    _photoPreparationCancelled = false;
    return _photoPreparation = _sendPhotoToModel(photo, language: language, childAge: childAge);
  }

  Future<bool> _sendPhotoToModel(Uint8List photo, {required AppLanguage language, required int childAge}) async {
    // Si había una respuesta interrumpida, se espera a que el motor la suelte.
    await _activeGeneration?.timeout(InteractionTimings.interruptedGenerationGrace, onTimeout: () {});
    try {
      if (!_languageModel.hasConversation) {
        await _languageModel.startConversation(SystemInstruction.build(language: language, childAge: childAge));
      }
      // Cancelada mientras se abría la conversación: no se llega a enviar.
      if (_photoPreparationCancelled) return false;
      _photoPendingForModel = false;
      final query = ModelQuery(
        text: CharacterPhrases.forLanguage(language).photoPreparationInstruction,
        imageBytes: photo,
      );
      await for (final _ in _languageModel.ask(query)) {
        if (_photoPreparationCancelled) break;
      }
      if (_photoPreparationCancelled) {
        // Al cortar, el motor puede haber olvidado la imagen: irá con la pregunta.
        _photoPendingForModel = _photoForModel != null;
        return false;
      }
      _nextAnswerFollowsPhotoPreparation = true;
      return true;
    } catch (error) {
      debugPrint('Preparación de la foto: $error');
      await _resetAfterFailure();
      return false;
    } finally {
      _photoPreparation = null;
    }
  }

  /// Corta la preparación de la foto, si está en curso, y espera a que acabe.
  Future<void> _cancelPhotoPreparation() async {
    final preparationInProgress = _photoPreparation;
    if (preparationInProgress == null) return;
    _photoPreparationCancelled = true;
    await _languageModel.stopGeneration();
    await preparationInProgress.timeout(InteractionTimings.interruptedGenerationGrace, onTimeout: () => false);
  }

  /// Interrumpe la generación en curso, si la hay.
  ///
  /// No afecta a la preparación de la foto (ver [preparePhoto]).
  Future<void> interrupt() async {
    if (!_generationInProgress) return;
    await _languageModel.stopGeneration();
    // Tras parar, el motor puede olvidar la imagen: se reenviará en el siguiente turno.
    _photoPendingForModel = _photoForModel != null;
  }

  /// Responde a [question] en el idioma [language], para un niño de [childAge] años.
  ///
  /// - [isStillWanted] permite cortar la respuesta si el niño ya ha hecho otra cosa.
  /// - [onSpeakableChunk] recibe cada fragmento seguro que se puede decir y el
  ///   texto visible acumulado.
  /// - [onDiagramRequested] recibe el diagrama que el modelo quiere enseñar,
  ///   en cuanto lo pide y antes de que termine de hablar.
  /// - [onFirstToken] y [onTurnPrepared] sirven para el diagnóstico.
  Future<AnswerResult> answer({
    required ChildQuestion question,
    required AppLanguage language,
    required int childAge,
    required bool Function() isStillWanted,
    required void Function(String chunk, String visibleAnswer) onSpeakableChunk,
    void Function(DiagramTopic topic)? onDiagramRequested,
    VoidCallback? onFirstToken,
    void Function(PreparedTurn preparedTurn)? onTurnPrepared,
  }) async {
    // Si el modelo aún está procesando la foto, se espera: cortarlo obligaría a
    // enviarla otra vez con la pregunta y se perdería todo lo ya procesado.
    final photoWaitStopwatch = Stopwatch()..start();
    final preparationInProgress = _photoPreparation;
    if (preparationInProgress != null) {
      final photoPrepared = await preparationInProgress.timeout(
        InteractionTimings.photoPreparationLimit,
        onTimeout: () => false,
      );
      if (!photoPrepared) await _cancelPhotoPreparation();
    }
    final photoWaitMilliseconds = preparationInProgress == null ? 0 : photoWaitStopwatch.elapsedMilliseconds;
    // Si había una generación interrumpida, se espera a que el motor la suelte.
    await _activeGeneration?.timeout(InteractionTimings.interruptedGenerationGrace, onTimeout: () {});
    if (!isStillWanted()) return const AnswerResult(outcome: AnswerOutcome.interrupted);

    final generationFinished = Completer<void>();
    _activeGeneration = generationFinished.future;
    _generationInProgress = true;
    final phrases = CharacterPhrases.forLanguage(language);
    try {
      final preparedTurn = await _prepareTurn(
        question: question,
        language: language,
        childAge: childAge,
        phrases: phrases,
        photoWaitMilliseconds: photoWaitMilliseconds,
      );
      onTurnPrepared?.call(preparedTurn);
      final query = ModelQuery(
        text: preparedTurn.prompt,
        imageBytes: preparedTurn.imageSent ? _photoForModel : null,
        audioWavBytes: switch (question) {
          AudioQuestion(:final wavBytes) => wavBytes,
          TextQuestion() => null,
        },
      );
      if (preparedTurn.imageSent) _photoPendingForModel = false;

      final chunker = AnswerChunker(
        safetyGuard: SafetyGuard.forLanguage(language),
        conversationContext: _conversationContext(question),
      );
      final rawAnswer = StringBuffer();
      // Tras preparar la foto, el modelo a veces empieza repitiendo el «Vale» de
      // la preparación: si el primer fragmento es solo eso, no se dice ni se muestra.
      var firstChunkPending = _nextAnswerFollowsPhotoPreparation;
      var acknowledgementDropped = false;
      _nextAnswerFollowsPhotoPreparation = false;
      String visibleSoFar() {
        final visibleText = SpeechTextCleaner.clean(chunker.visibleText);
        return acknowledgementDropped ? visibleText.replaceFirst(_leadingPreparationAcknowledgement, '') : visibleText;
      }

      void deliver(String chunk) {
        if (firstChunkPending) {
          firstChunkPending = false;
          if (_preparationAcknowledgementChunk.hasMatch(chunk.trim())) {
            acknowledgementDropped = true;
            return;
          }
        }
        onSpeakableChunk(chunk, visibleSoFar());
      }

      DiagramTopic? requestedDiagram;
      void handleDiagramRequest(DiagramTopic topic) {
        if (!isStillWanted()) return;
        requestedDiagram = topic;
        onDiagramRequested?.call(topic);
      }

      var photoRequested = false;
      void handlePhotoRequest() {
        if (isStillWanted()) photoRequested = true;
      }

      await for (final token in _languageModel.ask(
        query,
        onDiagramRequested: handleDiagramRequest,
        onPhotoRequested: handlePhotoRequest,
      )) {
        if (!isStillWanted()) return const AnswerResult(outcome: AnswerOutcome.interrupted);
        if (rawAnswer.isEmpty) onFirstToken?.call();
        rawAnswer.write(token);
        chunker.add(token).forEach(deliver);
      }
      if (!isStillWanted()) return const AnswerResult(outcome: AnswerOutcome.interrupted);
      chunker.close().forEach(deliver);

      if (photoRequested) {
        // Es una orden, no una pregunta: no entra en el historial y, si el
        // modelo no ha dicho nada, tampoco es un fallo.
        return AnswerResult(
          outcome: AnswerOutcome.answered,
          visibleAnswer: visibleSoFar(),
          rawAnswer: rawAnswer.toString(),
          blockedSentences: List.unmodifiable(chunker.blockedSentences),
          photoRequested: true,
        );
      }
      final shownDiagram = requestedDiagram;
      if (rawAnswer.toString().trim().isEmpty && shownDiagram == null) {
        await _resetAfterFailure();
        return const AnswerResult(outcome: AnswerOutcome.failed);
      }
      var visibleAnswer = visibleSoFar();
      if (visibleAnswer.isEmpty && shownDiagram != null) {
        // El modelo enseñó el diagrama pero no dijo nada: no es un fallo, y
        // reconstruir la conversación obligaría a volver a procesar la foto.
        visibleAnswer = phrases.lookAtDiagram;
        onSpeakableChunk(visibleAnswer, visibleAnswer);
      } else if (visibleAnswer.isEmpty) {
        // El filtro lo ha bloqueado todo: se responde con la alternativa prudente.
        visibleAnswer = phrases.unsafeAnswerFallback;
        onSpeakableChunk(visibleAnswer, visibleAnswer);
      }
      _turns.add(ConversationTurn(question: question.historyText, answer: visibleAnswer));
      return AnswerResult(
        outcome: AnswerOutcome.answered,
        visibleAnswer: visibleAnswer,
        rawAnswer: rawAnswer.toString(),
        blockedSentences: List.unmodifiable(chunker.blockedSentences),
        diagram: shownDiagram,
      );
    } catch (error) {
      // Cualquier fallo del motor (excepción o error) se trata igual: el niño
      // oye una frase amable y el siguiente intento empieza limpio.
      debugPrint('Error del modelo: $error');
      await _resetAfterFailure();
      return const AnswerResult(outcome: AnswerOutcome.failed);
    } finally {
      _generationInProgress = false;
      generationFinished.complete();
    }
  }

  /// Decide si hace falta conversación nueva, si va la foto y el texto exacto.
  Future<PreparedTurn> _prepareTurn({
    required ChildQuestion question,
    required AppLanguage language,
    required int childAge,
    required CharacterPhrases phrases,
    required int photoWaitMilliseconds,
  }) async {
    final contextTokensBefore = _languageModel.usedContextTokens;
    final contextNearlyFull = (contextTokensBefore ?? 0) >= ModelConfig.contextRebuildThresholdTokens;
    if (_languageModel.hasConversation && contextNearlyFull) {
      await _languageModel.endConversation();
    }

    var startedNewConversation = false;
    if (!_languageModel.hasConversation) {
      await _languageModel.startConversation(SystemInstruction.build(language: language, childAge: childAge));
      startedNewConversation = true;
      _photoPendingForModel = _photoForModel != null;
    }

    final questionText = switch (question) {
      TextQuestion(:final text) => text,
      AudioQuestion() => phrases.audioQuestionInstruction,
    };
    final summaryPrefix = startedNewConversation && _turns.isNotEmpty
        ? phrases.conversationSummary([
            for (final turn in _turns.sublist(math.max(0, _turns.length - _summaryTurnCount)))
              (question: turn.question, answer: turn.answer),
          ], aboutPhoto: _photoForModel != null)
        : '';

    return PreparedTurn(
      prompt: '$summaryPrefix$questionText',
      imageSent: _photoForModel != null && _photoPendingForModel,
      startedNewConversation: startedNewConversation,
      contextTokensBefore: contextTokensBefore,
      photoWaitMilliseconds: photoWaitMilliseconds,
    );
  }

  /// Texto previo de la conversación, para que el filtro sepa de qué se habla.
  String _conversationContext(ChildQuestion question) =>
      [for (final turn in _turns) '${turn.question} ${turn.answer}', question.historyText].join(' ');

  /// Tras un fallo se abre una conversación limpia en el siguiente intento.
  Future<void> _resetAfterFailure() async {
    _photoPendingForModel = _photoForModel != null;
    await _languageModel.endConversation();
  }
}

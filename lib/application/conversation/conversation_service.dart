/// Caso de uso central: conversar con el modelo sobre la foto del niño.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../../core/config/interaction_timings.dart';
import '../../core/config/model_config.dart';
import '../../core/language/app_language.dart';
import '../../core/language/character_phrases.dart';
import '../../core/language/system_instruction.dart';
import '../../core/text/answer_chunker.dart';
import '../../core/text/speech_text_cleaner.dart';
import '../../domain/models/child_question.dart';
import '../../domain/models/conversation_turn.dart';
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
  });

  /// Cómo terminó el intento.
  final AnswerOutcome outcome;

  /// Texto que se mostró y se dijo al niño.
  final String visibleAnswer;

  /// Respuesta completa del modelo, sin filtrar.
  final String rawAnswer;

  /// Frases bloqueadas por el filtro de seguridad.
  final List<String> blockedSentences;
}

/// Datos del turno que se van a enviar al modelo (para el diagnóstico).
final class PreparedTurn {
  /// Crea la descripción del turno.
  const PreparedTurn({
    required this.prompt,
    required this.imageSent,
    required this.startedNewConversation,
    required this.contextTokensBefore,
  });

  /// Texto exacto que recibe el modelo.
  final String prompt;

  /// Si el turno lleva la foto.
  final bool imageSent;

  /// Si se ha abierto una conversación nueva para este turno.
  final bool startedNewConversation;

  /// Tokens ocupados antes del turno.
  final int? contextTokensBefore;
}

/// Gestiona la conversación con el modelo: la foto, el contexto, el filtro de
/// seguridad y el troceado de la respuesta en fragmentos que se pueden decir.
///
/// No habla ni dibuja nada: entrega los fragmentos por callback y deja que el
/// controlador decida qué hacer con ellos. Así se puede probar sin móvil.
///
/// Reglas que aplica:
/// - La foto se envía en el primer turno de cada conversación y no se repite.
/// - Si una generación se interrumpe, la foto se vuelve a enviar en el turno
///   siguiente, porque el motor puede haberla olvidado.
/// - Antes de que se llene el contexto (y la librería descarte la foto), abre
///   una conversación nueva con la foto y un resumen de los últimos turnos.
class ConversationService {
  /// Crea el servicio sobre el [languageModel] indicado.
  ConversationService({required LanguageModel languageModel}) : _languageModel = languageModel;

  /// Número de turnos previos que se incluyen en el resumen al rehacer la conversación.
  static const int _summaryTurnCount = 3;

  final LanguageModel _languageModel;
  final List<ConversationTurn> _turns = [];
  Uint8List? _photoForModel;
  bool _photoPendingForModel = false;
  bool _generationInProgress = false;
  Future<void>? _activeGeneration;
  String _conversationId = '';

  /// Turnos de la conversación actual.
  List<ConversationTurn> get turns => List.unmodifiable(_turns);

  /// Identificador de la conversación actual (para guardar recuerdos).
  String get conversationId => _conversationId;

  /// Indica si la siguiente pregunta llevará la foto.
  bool get photoPendingForModel => _photoPendingForModel;

  /// Empieza un tema nuevo con una foto ya preparada para el modelo.
  Future<void> startPhotoTopic(Uint8List photoForModel) async {
    _photoForModel = photoForModel;
    _photoPendingForModel = true;
    _turns.clear();
    _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    await _languageModel.endConversation();
  }

  /// Cierra la conversación del motor conservando la foto y el historial.
  ///
  /// Se usa al cambiar de idioma: la instrucción de sistema cambia y hace falta
  /// una conversación nueva, pero el niño sigue hablando de la misma foto.
  Future<void> restartKeepingPhoto() async {
    await _languageModel.endConversation();
    _photoPendingForModel = _photoForModel != null;
  }

  /// Olvida la foto y la conversación (privacidad).
  Future<void> forget() async {
    _photoForModel = null;
    _photoPendingForModel = false;
    _turns.clear();
    _conversationId = '';
    await _languageModel.endConversation();
  }

  /// Interrumpe la generación en curso, si la hay.
  Future<void> interrupt() async {
    if (!_generationInProgress) return;
    await _languageModel.stopGeneration();
    // Tras parar, el motor puede olvidar la imagen: se reenviará en el siguiente turno.
    _photoPendingForModel = _photoForModel != null;
  }

  /// Responde a [question] en el idioma [language].
  ///
  /// - [isStillWanted] permite cortar la respuesta si el niño ya ha hecho otra cosa.
  /// - [onSpeakableChunk] recibe cada fragmento seguro que se puede decir y el
  ///   texto visible acumulado.
  /// - [onFirstToken] y [onTurnPrepared] sirven para el diagnóstico.
  Future<AnswerResult> answer({
    required ChildQuestion question,
    required AppLanguage language,
    required bool Function() isStillWanted,
    required void Function(String chunk, String visibleAnswer) onSpeakableChunk,
    VoidCallback? onFirstToken,
    void Function(PreparedTurn preparedTurn)? onTurnPrepared,
  }) async {
    // Si había una generación interrumpida, se espera a que el motor la suelte.
    await _activeGeneration?.timeout(InteractionTimings.interruptedGenerationGrace, onTimeout: () {});
    if (!isStillWanted()) return const AnswerResult(outcome: AnswerOutcome.interrupted);

    final generationFinished = Completer<void>();
    _activeGeneration = generationFinished.future;
    _generationInProgress = true;
    final phrases = CharacterPhrases.forLanguage(language);
    try {
      final preparedTurn = await _prepareTurn(question: question, language: language, phrases: phrases);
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

      final chunker = AnswerChunker(conversationContext: _conversationContext(question));
      final rawAnswer = StringBuffer();
      await for (final token in _languageModel.ask(query)) {
        if (!isStillWanted()) return const AnswerResult(outcome: AnswerOutcome.interrupted);
        if (rawAnswer.isEmpty) onFirstToken?.call();
        rawAnswer.write(token);
        for (final chunk in chunker.add(token)) {
          onSpeakableChunk(chunk, SpeechTextCleaner.clean(chunker.visibleText));
        }
      }
      if (!isStillWanted()) return const AnswerResult(outcome: AnswerOutcome.interrupted);
      for (final chunk in chunker.close()) {
        onSpeakableChunk(chunk, SpeechTextCleaner.clean(chunker.visibleText));
      }

      if (rawAnswer.toString().trim().isEmpty) {
        await _resetAfterFailure();
        return const AnswerResult(outcome: AnswerOutcome.failed);
      }
      var visibleAnswer = SpeechTextCleaner.clean(chunker.visibleText);
      if (visibleAnswer.isEmpty) {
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
    required CharacterPhrases phrases,
  }) async {
    final contextTokensBefore = _languageModel.usedContextTokens;
    final contextNearlyFull = (contextTokensBefore ?? 0) >= ModelConfig.contextRebuildThresholdTokens;
    if (_languageModel.hasConversation && contextNearlyFull) {
      await _languageModel.endConversation();
    }

    var startedNewConversation = false;
    if (!_languageModel.hasConversation) {
      await _languageModel.startConversation(SystemInstruction.forLanguage(language));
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
          ])
        : '';

    return PreparedTurn(
      prompt: '$summaryPrefix$questionText',
      imageSent: _photoForModel != null && _photoPendingForModel,
      startedNewConversation: startedNewConversation,
      contextTokensBefore: contextTokensBefore,
    );
  }

  /// Texto previo de la conversación, para que el filtro sepa de qué se habla.
  String _conversationContext(ChildQuestion question) => [
        for (final turn in _turns) '${turn.question} ${turn.answer}',
        question.historyText,
      ].join(' ');

  /// Tras un fallo se abre una conversación limpia en el siguiente intento.
  Future<void> _resetAfterFailure() async {
    _photoPendingForModel = _photoForModel != null;
    await _languageModel.endConversation();
  }
}

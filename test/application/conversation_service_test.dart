// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Tests del servicio de conversación: envío de la foto, preguntas, interrupciones y fallos del modelo.

import 'dart:typed_data';

import 'package:co_mundo/application/conversation/conversation_service.dart';
import 'package:co_mundo/core/config/model_config.dart';
import 'package:co_mundo/core/language/app_language.dart';
import 'package:co_mundo/core/language/character_phrases.dart';
import 'package:co_mundo/domain/models/child_age.dart';
import 'package:co_mundo/domain/models/child_question.dart';
import 'package:co_mundo/domain/models/diagram_topic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  late FakeLanguageModel languageModel;
  late ConversationService conversation;
  late List<String> spokenChunks;
  final photo = Uint8List.fromList(List.filled(16, 7));

  setUp(() {
    languageModel = FakeLanguageModel();
    conversation = ConversationService(languageModel: languageModel);
    spokenChunks = [];
  });

  Future<AnswerResult> ask(String question, {bool Function()? isStillWanted}) => conversation.answer(
    question: TextQuestion(question),
    language: AppLanguage.spanishSpain,
    childAge: ChildAge.assumed,
    isStillWanted: isStillWanted ?? () => true,
    onSpeakableChunk: (chunk, _) => spokenChunks.add(chunk),
  );

  test('la foto va en el primer turno y no se repite', () async {
    await conversation.startPhotoTopic(photo);
    languageModel.scriptedReplies.addAll(['Es un osito.', 'Es marrón.']);

    await ask('¿Qué es?');
    await ask('¿De qué color es?');

    expect(languageModel.receivedQueries[0].imageBytes, isNotNull);
    expect(languageModel.receivedQueries[1].imageBytes, isNull);
    expect(languageModel.systemInstructions, hasLength(1));
  });

  test('si el modelo pide la foto, no es un fallo aunque no diga nada y no entra en el historial', () async {
    await conversation.startPhotoTopic(photo);
    languageModel
      ..requestPhotoOnNextQuery = true
      ..scriptedReplies.add('');

    final result = await ask('¡Saca la foto!');

    expect(result.outcome, AnswerOutcome.answered);
    expect(result.photoRequested, isTrue);
    expect(conversation.turns, isEmpty);
  });

  test('la pregunta llega al modelo tal cual, sin envoltorios', () async {
    await conversation.startPhotoTopic(photo);
    await ask('¿se ha roto');
    expect(languageModel.receivedQueries.single.text, '¿se ha roto');
  });

  test('tras una interrupción, la foto se vuelve a enviar', () async {
    await conversation.startPhotoTopic(photo);
    languageModel
      ..scriptedReplies.addAll(['Es un osito muy suave y bonito que te mira.', 'Es marrón.'])
      ..delayBetweenWords = const Duration(milliseconds: 20);

    var stillWanted = true;
    final interruptedAnswer = ask('¿Qué es?', isStillWanted: () => stillWanted);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    stillWanted = false;
    await conversation.interrupt();
    expect((await interruptedAnswer).outcome, AnswerOutcome.interrupted);

    await ask('¿De qué color es?');
    expect(languageModel.stopCount, 1);
    expect(languageModel.receivedQueries.last.imageBytes, isNotNull);
  });

  test('con el contexto casi lleno abre una conversación nueva con la foto y un resumen', () async {
    await conversation.startPhotoTopic(photo);
    languageModel.scriptedReplies.addAll(['Es un osito.', 'Es marrón.']);
    await ask('¿Qué es?');

    languageModel.simulatedContextTokens = ModelConfig.contextRebuildThresholdTokens + 1;
    await ask('¿De qué color es?');

    final lastQuery = languageModel.receivedQueries.last;
    expect(languageModel.systemInstructions, hasLength(2));
    expect(lastQuery.imageBytes, isNotNull);
    expect(lastQuery.text, contains('¿Qué es?'), reason: 'el resumen incluye lo hablado');
    expect(lastQuery.text, endsWith('¿De qué color es?'));
  });

  test('al cambiar de edad o de idioma, la conversación nueva no arrastra las respuestas anteriores', () async {
    await conversation.startPhotoTopic(photo);
    languageModel.scriptedReplies.addAll(['El agua sube y baja.', 'El agua se evapora y forma nubes.']);
    await ask('¿Por qué llueve?');

    await conversation.restartKeepingPhoto(keepTurns: false);
    await ask('¿Por qué llueve?');

    final lastQuery = languageModel.receivedQueries.last;
    expect(languageModel.systemInstructions, hasLength(2));
    expect(lastQuery.imageBytes, isNotNull, reason: 'la foto se conserva');
    expect(lastQuery.text, '¿Por qué llueve?', reason: 'sin resumen de la respuesta anterior');
  });

  test('al cambiar el motor se conserva el historial y se resume', () async {
    await conversation.startPhotoTopic(photo);
    languageModel.scriptedReplies.addAll(['Es un osito.', 'Es marrón.']);
    await ask('¿Qué es?');

    await conversation.restartKeepingPhoto();
    await ask('¿De qué color es?');
    expect(languageModel.receivedQueries.last.text, contains('Es un osito.'));
  });

  test('sin foto, el resumen no habla de «la misma foto»', () async {
    languageModel.scriptedReplies.addAll(['Llueve porque el agua sube.', 'Sí, mucho.']);
    await ask('¿Por qué llueve?');

    languageModel.simulatedContextTokens = ModelConfig.contextRebuildThresholdTokens + 1;
    await ask('¿Llueve mucho?');

    final lastQuery = languageModel.receivedQueries.last;
    expect(lastQuery.text, contains('Llueve porque el agua sube.'));
    expect(lastQuery.text, isNot(contains('foto')));
  });

  test('si el filtro lo bloquea todo, responde con la alternativa prudente', () async {
    languageModel.scriptedReplies.add('¿Te gustaría tocarlo?');
    final result = await ask('¿Qué es esto?');

    expect(result.outcome, AnswerOutcome.answered);
    expect(result.blockedSentences, isNotEmpty);
    expect(spokenChunks.join(' '), isNot(contains('tocarlo')));
    expect(result.visibleAnswer, contains('más de cerca'));
  });

  test('si el modelo falla, el siguiente intento abre una conversación limpia con la foto', () async {
    await conversation.startPhotoTopic(photo);
    languageModel.failNextQuery = true;

    final failedResult = await ask('¿Qué es?');
    expect(failedResult.outcome, AnswerOutcome.failed);

    await ask('¿Qué es?');
    expect(languageModel.systemInstructions, hasLength(2));
    expect(languageModel.receivedQueries.last.imageBytes, isNotNull);
  });

  test('una pregunta por audio envía el audio y una instrucción breve', () async {
    final audio = Uint8List.fromList(List.filled(32, 1));
    await conversation.answer(
      question: AudioQuestion(audio),
      language: AppLanguage.spanishSpain,
      childAge: ChildAge.assumed,
      isStillWanted: () => true,
      onSpeakableChunk: (_, _) {},
    );
    final query = languageModel.receivedQueries.single;
    expect(query.audioWavBytes, same(audio));
    expect(query.text, contains('audio'));
  });

  group('foto procesada nada más hacerla', () {
    Future<bool> preparePhoto() =>
        conversation.preparePhoto(language: AppLanguage.spanishSpain, childAge: ChildAge.assumed);

    test('la foto se envía al prepararla y no se repite en la primera pregunta', () async {
      await conversation.startPhotoTopic(photo);
      languageModel.scriptedReplies.addAll(['Vale.', 'Es un osito.']);

      expect(await preparePhoto(), isTrue);
      await ask('¿Qué es?');

      final preparationQuery = languageModel.receivedQueries.first;
      expect(preparationQuery.imageBytes, same(photo));
      expect(preparationQuery.text, CharacterPhrases.forLanguage(AppLanguage.spanishSpain).photoPreparationInstruction);
      expect(languageModel.receivedQueries.last.imageBytes, isNull);
      expect(languageModel.systemInstructions, hasLength(1));
      expect(conversation.turns, hasLength(1), reason: 'la preparación no cuenta como turno');
    });

    test('la pregunta espera a la preparación y pulsar la oreja no la corta', () async {
      await conversation.startPhotoTopic(photo);
      languageModel
        ..scriptedReplies.addAll(['Vale vale vale vale vale.', 'Es un osito.'])
        ..delayBetweenWords = const Duration(milliseconds: 20);

      final preparation = preparePhoto();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await conversation.interrupt();
      final answering = ask('¿Qué es?');

      expect(await preparation, isTrue);
      expect((await answering).outcome, AnswerOutcome.answered);
      expect(languageModel.stopCount, 0);
      expect(languageModel.receivedQueries.last.imageBytes, isNull);
    });

    test('una foto nueva cancela la preparación y viaja con la pregunta', () async {
      final otherPhoto = Uint8List.fromList(List.filled(16, 9));
      await conversation.startPhotoTopic(photo);
      languageModel
        ..scriptedReplies.addAll(['Vale vale vale vale vale vale.', 'Es otra cosa.'])
        ..delayBetweenWords = const Duration(milliseconds: 20);

      final preparation = preparePhoto();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await conversation.startPhotoTopic(otherPhoto);

      expect(await preparation, isFalse);
      await ask('¿Y esto?');
      expect(languageModel.receivedQueries.last.imageBytes, same(otherPhoto));
    });

    test('el «Vale» repetido de la preparación no se dice ni se muestra', () async {
      await conversation.startPhotoTopic(photo);
      languageModel.scriptedReplies.addAll(['Vale.', 'Vale. Es un osito de peluche.', 'Vale, es marrón.']);

      await preparePhoto();
      final firstAnswer = await ask('¿Qué es?');
      expect(spokenChunks, isNot(contains('Vale.')));
      expect(firstAnswer.visibleAnswer, 'Es un osito de peluche.');

      final secondAnswer = await ask('¿De qué color es?');
      expect(secondAnswer.visibleAnswer, startsWith('Vale'), reason: 'solo se descarta tras la preparación');
    });

    test('sin foto no hay nada que preparar', () async {
      expect(await preparePhoto(), isFalse);
      expect(languageModel.receivedQueries, isEmpty);
    });
  });

  group('diagramas con la herramienta show_diagram', () {
    test('el diagrama se avisa al pedirlo y la respuesta hablada sigue llegando', () async {
      await conversation.startPhotoTopic(photo);
      languageModel
        ..scriptedDiagrams.add(DiagramTopic.plantParts)
        ..scriptedReplies.add('Tiene raíz, tallo y hojas.');
      final requestedDiagrams = <DiagramTopic>[];

      final result = await conversation.answer(
        question: const TextQuestion('¿Qué partes tiene una planta?'),
        language: AppLanguage.spanishSpain,
        childAge: ChildAge.assumed,
        isStillWanted: () => true,
        onSpeakableChunk: (chunk, _) => spokenChunks.add(chunk),
        onDiagramRequested: requestedDiagrams.add,
      );

      expect(requestedDiagrams, [DiagramTopic.plantParts]);
      expect(result.diagram, DiagramTopic.plantParts);
      expect(result.outcome, AnswerOutcome.answered);
      expect(spokenChunks.join(), contains('raíz'));
    });

    test('un diagrama sin palabras no es un fallo y no reconstruye la conversación', () async {
      await conversation.startPhotoTopic(photo);
      languageModel
        ..scriptedDiagrams.add(DiagramTopic.waterCycle)
        ..scriptedReplies.add('');

      final result = await ask('¿Cómo se forma la lluvia?');

      expect(result.outcome, AnswerOutcome.answered);
      expect(result.visibleAnswer, CharacterPhrases.forLanguage(AppLanguage.spanishSpain).lookAtDiagram);
      // Una sola conversación: no se ha vuelto a procesar la foto.
      expect(languageModel.systemInstructions, hasLength(1));
    });

    test('sin diagrama, una respuesta vacía sigue contando como fallo', () async {
      await conversation.startPhotoTopic(photo);
      languageModel.scriptedReplies.add('');
      final result = await ask('¿Qué es?');
      expect(result.outcome, AnswerOutcome.failed);
      expect(result.diagram, isNull);
    });
  });
}

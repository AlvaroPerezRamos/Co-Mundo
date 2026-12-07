// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Tests del orquestador de la experiencia del niño.

import 'dart:typed_data';

import 'package:co_mundo/application/diagnostics/turn_trace.dart';
import 'package:co_mundo/application/listening/hearing_strategy.dart';
import 'package:co_mundo/domain/models/recorded_audio.dart';
import 'package:co_mundo/state/buddy_controller.dart';
import 'package:co_mundo/state/buddy_state.dart';
import 'package:co_mundo/state/diagnostics_controller.dart';
import 'package:co_mundo/state/providers.dart';
import 'package:co_mundo/state/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late FakeLanguageModel languageModel;
  late FakeSpeechSynthesizer speechSynthesizer;
  late FakeSpeechRecognizer speechRecognizer;
  late FakeVoiceRecorder voiceRecorder;
  late FakePhotoCamera photoCamera;

  setUp(() async {
    // Sin «manos libres» para que los tests no dependan de la escucha en segundo plano,
    // y en español, porque los tests comprueban las frases del personaje.
    SharedPreferences.setMockInitialValues({'co_mundo.hands_free': false, 'co_mundo.language': 'es-ES'});
    final preferences = await SharedPreferences.getInstance();
    languageModel = FakeLanguageModel();
    speechSynthesizer = FakeSpeechSynthesizer();
    speechRecognizer = FakeSpeechRecognizer();
    voiceRecorder = FakeVoiceRecorder();
    photoCamera = FakePhotoCamera();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        languageModelProvider.overrideWithValue(languageModel),
        speechSynthesizerProvider.overrideWithValue(speechSynthesizer),
        speechRecognizerProvider.overrideWithValue(speechRecognizer),
        voiceRecorderProvider.overrideWithValue(voiceRecorder),
        photoCameraProvider.overrideWithValue(photoCamera),
        soundEffectsProvider.overrideWithValue(FakeSoundEffects()),
        memoryRepositoryProvider.overrideWithValue(FakeMemoryRepository()),
        faceDetectorProvider.overrideWithValue(FakeFaceDetector()),
      ],
    );
    // El personaje nace en `waking` y en esa fase ignora la oreja y el ojo.
    // Se despierta igual que en la app real para que cada test parta de `idle`.
    await container.read(buddyProvider.notifier).wakeUp();
  });

  tearDown(() => container.dispose());

  BuddyController buddy() => container.read(buddyProvider.notifier);
  BuddyState currentState() => container.read(buddyProvider);

  test('pregunta escrita: reacciona, habla por fragmentos y termina en reposo', () async {
    languageModel.scriptedReplies.add('Es una farola. Da luz por la noche para que veamos bien.');
    await buddy().askTyped('¿Qué es esto?');

    expect(speechSynthesizer.spokenTexts.length, greaterThan(2), reason: 'reacción y varios fragmentos');
    expect(speechSynthesizer.spokenTexts.join(' '), contains('Da luz por la noche'));
    expect(currentState().phase, BuddyPhase.idle);
    expect(currentState().answer, contains('Es una farola.'));

    final trace = container.read(diagnosticsProvider).first;
    expect(trace.kind, TurnKind.typed);
    expect(trace.outcome, TurnOutcome.correct);
    expect(trace.firstTokenMilliseconds, isNotNull);
  });

  test('parar mientras habla detiene el modelo y deja al personaje en reposo', () async {
    languageModel
      ..scriptedReplies.add('Es una farola muy alta que da luz por la noche para que todos veamos.')
      ..delayBetweenWords = const Duration(milliseconds: 20);

    final answering = buddy().askTyped('¿Qué es?');
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await buddy().hush();
    await answering;

    expect(languageModel.stopCount, 1);
    expect(currentState().phase, BuddyPhase.idle);
    expect(speechSynthesizer.spokenTexts.last, contains('me callo'));
  });

  test('varias interrupciones seguidas no bloquean al personaje', () async {
    languageModel.delayBetweenWords = const Duration(milliseconds: 20);
    for (var attempt = 0; attempt < 3; attempt++) {
      languageModel.scriptedReplies.add('Una respuesta bastante larga que se va a interrumpir enseguida.');
      final answering = buddy().askTyped('Pregunta $attempt');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await buddy().hush();
      await answering;
    }

    languageModel
      ..delayBetweenWords = const Duration(milliseconds: 1)
      ..scriptedReplies.add('Ahora sí.');
    await buddy().askTyped('¿Me oyes?');
    expect(currentState().phase, BuddyPhase.idle);
    expect(currentState().answer, 'Ahora sí.');
  });

  test('con reconocedor local, la pregunta llega al modelo como texto', () async {
    speechRecognizer
      ..onDeviceAvailable = true
      ..nextTranscript = 'qué es esto';
    languageModel.scriptedReplies.add('Es un banco.');

    await buddy().earDown();
    await buddy().earUp();

    final query = languageModel.receivedQueries.single;
    expect(query.text, 'qué es esto');
    expect(query.audioWavBytes, isNull);
    expect(container.read(diagnosticsProvider).first.hearingMethod, HearingMethod.onDeviceRecognizer);
  });

  test('sin reconocedor local, la pregunta llega al modelo como audio', () async {
    final wavBytes = Uint8List.fromList(List.filled(64, 3));
    voiceRecorder.nextRecording = RecordedAudio(wavBytes: wavBytes, duration: const Duration(seconds: 2));
    languageModel.scriptedReplies.add('Es un buzón.');

    await buddy().earDown();
    await buddy().earUp();

    expect(languageModel.receivedQueries.single.audioWavBytes, same(wavBytes));
    expect(container.read(diagnosticsProvider).first.hearingMethod, HearingMethod.audioToModel);
  });

  test('si la pregunta va como audio y el modelo pide la foto, se abre la cámara', () async {
    voiceRecorder.nextRecording = RecordedAudio(wavBytes: Uint8List(64), duration: const Duration(seconds: 2));
    languageModel
      ..requestPhotoOnNextQuery = true
      ..scriptedReplies.add('');

    await buddy().earDown();
    await buddy().earUp();

    expect(photoCamera.openCount, 1);
    final voiceTrace = container.read(diagnosticsProvider).firstWhere((trace) => trace.kind == TurnKind.voice);
    expect(voiceTrace.outcome, TurnOutcome.photoCommand);
  });

  test('una pulsación demasiado corta pide mantener la oreja', () async {
    voiceRecorder.nextRecording = RecordedAudio(wavBytes: Uint8List(8), duration: const Duration(milliseconds: 200));

    await buddy().earDown();
    await buddy().earUp();

    expect(languageModel.receivedQueries, isEmpty);
    expect(speechSynthesizer.spokenTexts.last, contains('Mantén pulsada'));
  });

  test('arrastrar el dedo fuera de la oreja descarta la pregunta', () async {
    speechRecognizer.onDeviceAvailable = true;

    await buddy().earDown();
    await buddy().earUp(cancelled: true);

    expect(languageModel.receivedQueries, isEmpty);
    expect(speechSynthesizer.spokenTexts.last, contains('Lo olvido'));
  });

  test('elegir otra voz en la zona de padres la aplica al momento', () async {
    final configureCountBefore = speechSynthesizer.configureCount;
    await container
        .read(settingsProvider.notifier)
        .update((current) => current.copyWith(voiceName: () => 'es-es-x-eed-local'));

    expect(speechSynthesizer.configureCount, configureCountBefore + 1);
    expect(speechSynthesizer.lastVoiceName, 'es-es-x-eed-local');
  });

  test('borrar el historial olvida la foto', () async {
    await buddy().setPhotoForTesting(Uint8List.fromList(List.filled(16, 7)));
    expect(currentState().photo, isNotNull);

    await buddy().forgetEverything();
    expect(currentState().photo, isNull);
  });
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-01
// Versión: 1.0.0
// Descripción: Tests de la estrategia de escucha: cuándo usar el reconocedor local y cuándo enviar el audio al modelo.

import 'package:co_mundo/application/listening/hearing_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  late FakeSpeechRecognizer speechRecognizer;
  late DateTime currentTime;
  late HearingStrategySelector selector;

  setUp(() {
    speechRecognizer = FakeSpeechRecognizer()..onDeviceAvailable = true;
    currentTime = DateTime(2026);
    selector = HearingStrategySelector(
      speechRecognizer: speechRecognizer,
      voiceRecorder: FakeVoiceRecorder(),
      clock: () => currentTime,
    );
  });

  Future<HearingStrategy> selectAutomatic() =>
      selector.select(localeTag: 'es-ES', preference: HearingPreference.automatic);

  /// Simula que el niño mantiene pulsada la oreja durante [heldFor] y la suelta.
  Future<HearingResult> holdEar(HearingStrategy hearing, Duration heldFor) async {
    await hearing.start(localeTag: 'es-ES', onPartialTranscript: (_) {});
    currentTime = currentTime.add(heldFor);
    return hearing.finish();
  }

  test('si el reconocedor local no devuelve nada, la siguiente pregunta va como audio', () async {
    final firstHearing = await selectAutomatic();
    expect(firstHearing, isA<OnDeviceTranscriptionHearing>());

    expect(await holdEar(firstHearing, const Duration(seconds: 2)), isA<NothingHeard>());
    expect(await selectAutomatic(), isA<DirectAudioHearing>());
  });

  test('un toque corto sin texto no se toma como fallo del reconocedor', () async {
    final hearing = await selectAutomatic();

    expect(await holdEar(hearing, const Duration(milliseconds: 200)), isA<PressTooShort>());
    expect(await selectAutomatic(), isA<OnDeviceTranscriptionHearing>());
  });

  test('con texto, la pregunta se envía y se sigue usando el reconocedor local', () async {
    speechRecognizer.nextTranscript = 'qué es esto';
    final hearing = await selectAutomatic();

    final result = await holdEar(hearing, const Duration(seconds: 2));
    expect(result, isA<QuestionHeard>().having((heard) => heard.transcript, 'transcript', 'qué es esto'));
    expect(await selectAutomatic(), isA<OnDeviceTranscriptionHearing>());
  });

  test('una sesión nueva vuelve a probar el reconocedor local', () async {
    await holdEar(await selectAutomatic(), const Duration(seconds: 2));
    selector.resetSession();

    expect(await selectAutomatic(), isA<OnDeviceTranscriptionHearing>());
  });
}

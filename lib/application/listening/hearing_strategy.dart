// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Estrategias para obtener la pregunta del niño mientras pulsa la oreja.

/// Estrategias para obtener la pregunta del niño mientras pulsa la oreja.
library;

import '../../core/config/interaction_timings.dart';
import '../../domain/models/child_question.dart';
import '../../domain/ports/speech_recognizer.dart';
import '../../domain/ports/voice_recorder.dart';

/// Preferencia del adulto sobre cómo llega la pregunta al modelo.
enum HearingPreference {
  /// Reconocedor del móvil si está disponible; si no, audio al modelo.
  automatic,

  /// Enviar siempre el audio al modelo.
  alwaysAudio,
}

/// Cómo llegó la pregunta al modelo (para el diagnóstico).
enum HearingMethod {
  /// Transcrita con el reconocedor de voz del móvil.
  onDeviceRecognizer,

  /// Enviada como audio al modelo.
  audioToModel,

  /// Escrita por el adulto en el diagnóstico.
  typedText,
}

/// Lo que se ha obtenido al soltar la oreja.
sealed class HearingResult {
  /// Constructor base de los resultados.
  const HearingResult();
}

/// Hay una pregunta lista para enviar.
final class QuestionHeard extends HearingResult {
  /// Crea el resultado con la [question] y, si la hay, su [transcript].
  const QuestionHeard({required this.question, this.transcript = ''});

  /// Pregunta para el servicio de conversación.
  final ChildQuestion question;

  /// Texto reconocido, si la estrategia transcribe.
  final String transcript;
}

/// No se ha entendido nada.
final class NothingHeard extends HearingResult {
  /// Crea el resultado vacío.
  const NothingHeard();
}

/// La pulsación ha sido demasiado corta para ser una pregunta.
final class PressTooShort extends HearingResult {
  /// Crea el resultado.
  const PressTooShort();
}

/// Forma de escuchar al niño mientras mantiene pulsada la oreja.
///
/// Es un patrón Strategy: el controlador no sabe si se transcribe o se graba.
abstract interface class HearingStrategy {
  /// Método de escucha de la estrategia (para el diagnóstico).
  HearingMethod get method;

  /// Indica si la estrategia muestra la transcripción mientras se habla.
  bool get producesLiveTranscript;

  /// Empieza a escuchar. Devuelve `false` si no se pudo.
  Future<bool> start({required String localeTag, required void Function(String partialTranscript) onPartialTranscript});

  /// Deja de escuchar y devuelve lo obtenido.
  Future<HearingResult> finish();

  /// Cancela la escucha y descarta lo obtenido.
  Future<void> cancel();
}

/// Transcribe con el reconocedor de voz del móvil y envía texto al modelo.
///
/// Es la opción más rápida: el texto está listo al soltar la oreja.
///
/// Algunos móviles dicen tener reconocedor local pero no devuelven nunca texto.
/// Si el niño mantiene pulsada la oreja el tiempo suficiente y no llega nada,
/// se avisa con [_onRecognitionFailed] para que las siguientes preguntas se
/// envíen como audio al modelo.
final class OnDeviceTranscriptionHearing implements HearingStrategy {
  /// Crea la estrategia sobre [_speechRecognizer].
  ///
  /// `onRecognitionFailed` se llama cuando el reconocedor no devuelve texto
  /// tras una pulsación larga. `clock` permite fijar la hora en los tests.
  OnDeviceTranscriptionHearing(
    this._speechRecognizer, {
    required this._onRecognitionFailed,
    this._clock = DateTime.now,
  });

  final SpeechRecognizer _speechRecognizer;
  final void Function() _onRecognitionFailed;
  final DateTime Function() _clock;
  DateTime _listeningStartedAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  HearingMethod get method => HearingMethod.onDeviceRecognizer;

  @override
  bool get producesLiveTranscript => true;

  @override
  Future<bool> start({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  }) {
    _listeningStartedAt = _clock();
    return _speechRecognizer.startHeldListening(localeTag: localeTag, onPartialTranscript: onPartialTranscript);
  }

  @override
  Future<HearingResult> finish() async {
    final transcript = (await _speechRecognizer.stopHeldListening()).trim();
    if (transcript.isNotEmpty) return QuestionHeard(question: TextQuestion(transcript), transcript: transcript);

    final heldFor = _clock().difference(_listeningStartedAt);
    if (heldFor < InteractionTimings.minimumQuestionLength) return const PressTooShort();
    // Pulsación de pregunta sin ningún texto: el reconocedor local no funciona
    // en este móvil. Esta vez el niño tendrá que repetir; la próxima irá como audio.
    _onRecognitionFailed();
    return const NothingHeard();
  }

  @override
  Future<void> cancel() => _speechRecognizer.cancel();
}

/// Graba la voz y envía el audio directamente al modelo.
///
/// Se usa cuando el móvil no tiene reconocedor local para el idioma.
final class DirectAudioHearing implements HearingStrategy {
  /// Crea la estrategia sobre [voiceRecorder].
  DirectAudioHearing(this._voiceRecorder);

  final VoiceRecorder _voiceRecorder;

  @override
  HearingMethod get method => HearingMethod.audioToModel;

  @override
  bool get producesLiveTranscript => false;

  @override
  Future<bool> start({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  }) async {
    await _voiceRecorder.start();
    return true;
  }

  @override
  Future<HearingResult> finish() async {
    final recording = await _voiceRecorder.stop();
    if (recording == null) return const NothingHeard();
    if (recording.duration < InteractionTimings.minimumQuestionLength) return const PressTooShort();
    return QuestionHeard(question: AudioQuestion(recording.wavBytes));
  }

  @override
  Future<void> cancel() => _voiceRecorder.cancel();
}

/// Elige la estrategia de escucha según la preferencia y el dispositivo.
class HearingStrategySelector {
  /// Crea el selector con las dos estrategias posibles.
  ///
  /// [clock] permite fijar la hora en los tests.
  HearingStrategySelector({
    required SpeechRecognizer speechRecognizer,
    required VoiceRecorder voiceRecorder,
    DateTime Function() clock = DateTime.now,
  }) : _speechRecognizer = speechRecognizer,
       _audioHearing = DirectAudioHearing(voiceRecorder) {
    _transcriptionHearing = OnDeviceTranscriptionHearing(
      speechRecognizer,
      onRecognitionFailed: reportOnDeviceRecognitionFailure,
      clock: clock,
    );
  }

  final SpeechRecognizer _speechRecognizer;
  late final HearingStrategy _transcriptionHearing;
  final HearingStrategy _audioHearing;
  bool _onDeviceRecognitionFailed = false;

  /// Devuelve la estrategia que corresponde a [preference] para [localeTag].
  Future<HearingStrategy> select({required String localeTag, required HearingPreference preference}) async {
    if (preference == HearingPreference.alwaysAudio || _onDeviceRecognitionFailed) return _audioHearing;
    final onDeviceAvailable = await _speechRecognizer.isOnDeviceAvailable(localeTag);
    return onDeviceAvailable ? _transcriptionHearing : _audioHearing;
  }

  /// Registra que el reconocedor local ha fallado en uso real: durante el
  /// resto de la sesión se enviará el audio al modelo.
  void reportOnDeviceRecognitionFailure() => _onDeviceRecognitionFailed = true;

  /// Consulta ya si hay reconocedor local para [localeTag], para que la
  /// comprobación no coincida con la primera pulsación de la oreja.
  Future<void> prewarm(String localeTag) async {
    await _speechRecognizer.isOnDeviceAvailable(localeTag);
  }

  /// Vuelve a dar una oportunidad al reconocedor local (sesión nueva).
  void resetSession() => _onDeviceRecognitionFailed = false;
}

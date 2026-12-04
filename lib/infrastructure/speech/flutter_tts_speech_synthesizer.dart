// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [SpeechSynthesizer] con `flutter_tts`.

/// Implementación de [SpeechSynthesizer] con `flutter_tts`.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/text/speech_text_cleaner.dart';
import '../../domain/models/voice_option.dart';
import '../../domain/ports/speech_synthesizer.dart';
import 'local_voice_catalog.dart';

/// Voz del personaje con el motor de síntesis del sistema.
///
/// Decisiones de latencia y privacidad:
/// - Los fragmentos se entregan al motor nativo en cuanto existen y él los
///   encola (`QUEUE_ADD`), sin ida y vuelta a Dart ni silencios entre ellos.
/// - Se fuerza siempre una voz instalada en el móvil: sin latencia de red y
///   sin enviar el texto fuera del dispositivo.
class FlutterTtsSpeechSynthesizer implements SpeechSynthesizer {
  /// Modo de cola de Android que añade cada fragmento tras el anterior.
  static const int _androidQueueAddMode = 1;

  /// Tono algo más agudo de lo normal, que suena más tierno.
  static const double _voicePitch = 1.15;

  /// Margen fijo y por carácter antes de dar por terminada una cola que el
  /// motor no ha notificado (red de seguridad contra cuelgues).
  static const int _finishTimeoutBaseMilliseconds = 4000;
  static const int _finishTimeoutPerCharacterMilliseconds = 120;

  final FlutterTts _textToSpeech = FlutterTts();
  final ValueNotifier<bool> _isSpeaking = ValueNotifier(false);
  final ValueNotifier<int> _spokenWordCount = ValueNotifier(0);

  int _pendingUtterances = 0;
  int _queuedCharacters = 0;
  Completer<void>? _queueFinished;
  VoidCallback? _onFirstSound;

  /// Voz elegida, para el diagnóstico. Es un texto técnico y va en inglés.
  String _voiceDescription = 'not selected';

  @override
  String get description => _voiceDescription;

  @override
  ValueListenable<bool> get isSpeaking => _isSpeaking;

  @override
  ValueListenable<int> get spokenWordCount => _spokenWordCount;

  @override
  Future<void> initialize({required String localeTag, required double speechRate, String? voiceName}) async {
    await _textToSpeech.awaitSpeakCompletion(false);
    if (Platform.isAndroid) {
      try {
        await _textToSpeech.setQueueMode(_androidQueueAddMode);
      } on Exception catch (error) {
        debugPrint('Modo de cola del TTS: $error');
      }
    }
    await configure(localeTag: localeTag, speechRate: speechRate, voiceName: voiceName);
    _textToSpeech
      ..setStartHandler(_handleUtteranceStarted)
      ..setCompletionHandler(_handleUtteranceEnded)
      ..setErrorHandler((_) => _handleUtteranceEnded())
      ..setCancelHandler(() {})
      ..setProgressHandler((_, _, _, _) => _spokenWordCount.value++);
  }

  @override
  Future<void> configure({required String localeTag, required double speechRate, String? voiceName}) async {
    try {
      await _textToSpeech.setLanguage(localeTag);
    } on Exception catch (error) {
      debugPrint('Idioma $localeTag no disponible en el TTS: $error');
    }
    await _selectLocalVoice(localeTag, preferredName: voiceName);
    await _textToSpeech.setSpeechRate(speechRate);
    await _textToSpeech.setPitch(_voicePitch);
  }

  @override
  Future<List<VoiceOption>> offlineVoices(String localeTag) async {
    try {
      final engineVoices = await _textToSpeech.getVoices;
      if (engineVoices is! List<dynamic>) return const [];
      return LocalVoiceCatalog.offlineVoicesFor(engineVoices, localeTag);
    } on Exception catch (error) {
      debugPrint('Lista de voces del TTS: $error');
      return const [];
    }
  }

  /// Fija la voz local [preferredName] si sigue instalada para [localeTag]; si
  /// no, la mejor voz local de ese idioma.
  ///
  /// Nunca elige una voz de red: el texto no sale del móvil.
  Future<void> _selectLocalVoice(String localeTag, {String? preferredName}) async {
    try {
      final chosenVoice = LocalVoiceCatalog.choose(await offlineVoices(localeTag), preferredName: preferredName);
      if (chosenVoice == null) {
        _voiceDescription = 'no local voice for $localeTag (engine default voice)';
        return;
      }
      await _textToSpeech.setVoice({'name': chosenVoice.name, 'locale': chosenVoice.localeTag});
      final choiceOrigin = chosenVoice.name == preferredName ? 'chosen by the adult' : 'automatic';
      _voiceDescription = '${chosenVoice.name} · local · quality ${chosenVoice.qualityRank}/4 · $choiceOrigin';
    } on Exception catch (error) {
      _voiceDescription = 'error choosing the voice: $error';
    }
  }

  void _handleUtteranceStarted() {
    _isSpeaking.value = true;
    final firstSoundCallback = _onFirstSound;
    _onFirstSound = null;
    firstSoundCallback?.call();
  }

  void _handleUtteranceEnded() {
    _pendingUtterances = math.max(0, _pendingUtterances - 1);
    if (_pendingUtterances == 0) _markQueueFinished();
  }

  void _markQueueFinished() {
    _pendingUtterances = 0;
    _queuedCharacters = 0;
    _isSpeaking.value = false;
    _queueFinished?.complete();
    _queueFinished = null;
  }

  @override
  void notifyOnFirstSound(VoidCallback onFirstSound) => _onFirstSound = onFirstSound;

  @override
  void enqueue(String text) {
    final speakableText = SpeechTextCleaner.clean(text);
    if (speakableText.isEmpty) return;
    _pendingUtterances++;
    _queuedCharacters += speakableText.length;
    _queueFinished ??= Completer<void>();
    _isSpeaking.value = true;
    unawaited(
      _textToSpeech.speak(speakableText).catchError((Object error) {
        debugPrint('TTS: $error');
        _handleUtteranceEnded();
        return null;
      }),
    );
  }

  @override
  Future<void> say(String text) async {
    await stop();
    enqueue(text);
    await waitUntilFinished();
  }

  @override
  Future<void> waitUntilFinished() {
    final queueFinished = _queueFinished;
    if (queueFinished == null) return Future.value();
    final timeout = Duration(
      milliseconds: _finishTimeoutBaseMilliseconds + _queuedCharacters * _finishTimeoutPerCharacterMilliseconds,
    );
    return queueFinished.future.timeout(timeout, onTimeout: _markQueueFinished);
  }

  @override
  Future<void> stop() async {
    _onFirstSound = null;
    _markQueueFinished();
    try {
      await _textToSpeech.stop();
    } on Exception catch (error) {
      debugPrint('Parada del TTS: $error');
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    _isSpeaking.dispose();
    _spokenWordCount.dispose();
  }
}

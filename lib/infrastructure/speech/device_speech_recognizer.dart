// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [SpeechRecognizer] con `speech_to_text` y un canal nativo.

/// Implementación de [SpeechRecognizer] con `speech_to_text` y un canal nativo.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../domain/ports/speech_recognizer.dart';

/// Reconocimiento de voz dentro del móvil.
///
/// `speech_to_text` recurre en silencio a un reconocedor en red si no hay uno
/// local. Para evitarlo, antes de usarlo se pregunta al sistema, a través del
/// canal nativo `co_mundo/asr` (`MainActivity.kt`), si el idioma se puede
/// reconocer en el dispositivo. Ninguna escucha empieza si la respuesta es
/// «no» para su idioma, y todas piden además `onDevice: true`.
class DeviceSpeechRecognizer implements SpeechRecognizer {
  static const MethodChannel _onDeviceRecognitionChannel = MethodChannel('co_mundo/asr');

  /// Duración máxima de una escucha mantenida y pausa tolerada dentro de ella.
  static const Duration _heldListenMaximum = Duration(seconds: 60);
  static const Duration _heldPauseTolerance = Duration(seconds: 6);

  /// Duración y pausa de las escuchas cortas (orden «saca la foto»).
  static const Duration _shortListenMaximum = Duration(seconds: 15);
  static const Duration _shortPauseTolerance = Duration(seconds: 5);

  /// Espera máxima al resultado final tras soltar la oreja.
  static const Duration _finalResultWait = Duration(milliseconds: 700);

  /// Pausa antes de reabrir la escucha cuando el niño sigue pulsando.
  static const Duration _segmentRestartDelay = Duration(milliseconds: 60);

  /// Pausa antes de reintentar cuando el motor responde que está ocupado
  /// (`error_busy`): da tiempo a que se libere la sesión anterior.
  static const Duration _busyRetryDelay = Duration(milliseconds: 350);

  /// Reintentos seguidos ante `error_busy` antes de darlo por fallo.
  static const int _maximumBusyRetries = 3;

  /// Error del motor que indica que otra sesión de reconocimiento sigue viva.
  static const String _busyError = 'error_busy';

  /// Errores del motor que solo significan «no se ha dicho nada»: no son fallos
  /// del reconocedor y no impiden seguir escuchando mientras se pulsa la oreja.
  static const Set<String> _silenceErrors = {'error_no_match', 'error_speech_timeout'};

  final SpeechToText _speechToText = SpeechToText();
  final ValueNotifier<int> _stoppedCount = ValueNotifier(0);

  bool _engineReady = false;

  /// Disponibilidad del reconocedor local por idioma: cada idioma tiene su
  /// propio paquete, y que uno esté instalado no dice nada de los demás.
  final Map<String, bool> _onDeviceAvailabilityByLocale = {};

  /// Estado del reconocedor para el diagnóstico. Es un texto técnico y va en
  /// inglés, igual en todos los idiomas de la interfaz.
  String _availabilityDescription = 'not checked';

  /// Último error real del motor (no de silencio), visible en el diagnóstico.
  String? _lastFailure;

  /// Indica si hay una escucha abierta cuyo final todavía no se ha procesado.
  ///
  /// El motor avisa del mismo final varias veces (`notListening`, `done` y, a
  /// veces, un error). Sin esta marca, cada aviso cerraría un segmento y
  /// reabriría la escucha otra vez, con dos escuchas a la vez.
  bool _segmentActive = false;

  /// Reintentos consumidos ante `error_busy` en la escucha mantenida actual.
  int _busyRetries = 0;

  /// Si el próximo reinicio de segmento es un reintento por `error_busy`.
  bool _retryingAfterBusy = false;

  // Estado de la escucha mantenida: si el reconocedor corta por una pausa
  // mientras el dedo sigue en la oreja, se reabre y se concatenan los segmentos.
  bool _isHolding = false;
  String _heldLocaleTag = 'es-ES';
  final List<String> _completedSegments = [];
  String _currentSegment = '';
  String? _lastError;
  Completer<void>? _segmentFinished;
  void Function(String partialTranscript)? _onPartialTranscript;

  @override
  String get description =>
      _lastFailure == null ? _availabilityDescription : '$_availabilityDescription · last error: $_lastFailure';

  @override
  bool get isListening => _speechToText.isListening;

  @override
  ValueListenable<int> get stoppedCount => _stoppedCount;

  String get _transcriptSoFar =>
      [..._completedSegments, _currentSegment].where((segment) => segment.trim().isNotEmpty).join(' ').trim();

  @override
  Future<bool> isOnDeviceAvailable(String localeTag) async {
    final cachedAnswer = _onDeviceAvailabilityByLocale[localeTag];
    if (cachedAnswer != null) return cachedAnswer;
    if (!Platform.isAndroid) return _onDeviceAvailabilityByLocale[localeTag] = false;
    try {
      final rawStatus = await _onDeviceRecognitionChannel.invokeMethod<Map<Object?, Object?>>('status', {
        'lang': localeTag,
      });
      final status = rawStatus ?? const {};
      final onDevice = status['onDevice'] == true;
      final languageInstalled = status['installed'];
      if (onDevice && languageInstalled == false && status['supported'] == true) {
        // Pide al sistema el paquete de idioma; estará listo en próximas sesiones.
        unawaited(_onDeviceRecognitionChannel.invokeMethod<bool>('download', {'lang': localeTag}));
      }
      _availabilityDescription =
          '$localeTag · on-device recognizer: ${onDevice ? 'yes' : 'no'}'
          '${languageInstalled == null ? '' : ', language installed: ${languageInstalled == true ? 'yes' : 'no'}'}';
      return _onDeviceAvailabilityByLocale[localeTag] = onDevice && languageInstalled != false;
    } on PlatformException catch (error) {
      _availabilityDescription = '$localeTag · on-device recognizer: error ${error.message}';
      return _onDeviceAvailabilityByLocale[localeTag] = false;
    }
  }

  Future<bool> _ensureEngineReady() async {
    if (_engineReady) return true;
    try {
      _engineReady = await _speechToText.initialize(
        onError: (error) {
          debugPrint('Reconocimiento de voz: ${error.errorMsg}');
          final canRetryBusy = error.errorMsg == _busyError && _isHolding && _busyRetries < _maximumBusyRetries;
          if (canRetryBusy) {
            // El motor aún no ha soltado la sesión anterior: se reintenta en
            // lugar de dar la pregunta por perdida.
            _busyRetries++;
            _retryingAfterBusy = true;
            _lastFailure = error.errorMsg;
          } else if (!_silenceErrors.contains(error.errorMsg)) {
            _lastError = error.errorMsg;
            _lastFailure = error.errorMsg;
          }
          _handleSegmentEnded();
        },
        onStatus: (status) {
          if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) {
            _handleSegmentEnded();
          }
        },
      );
    } on Exception catch (error) {
      debugPrint('Inicio del reconocimiento de voz: $error');
      _engineReady = false;
    }
    return _engineReady;
  }

  void _handleSegmentEnded() {
    // Solo cuenta el primer aviso de cada final; los repetidos se ignoran.
    if (!_segmentActive) return;
    _segmentActive = false;
    _stoppedCount.value++;
    if (_currentSegment.trim().isNotEmpty) {
      _completedSegments.add(_currentSegment.trim());
      _currentSegment = '';
    }
    final segmentFinished = _segmentFinished;
    if (segmentFinished != null && !segmentFinished.isCompleted) segmentFinished.complete();
    if (_isHolding && _lastError == null) {
      // El niño ha hecho una pausa, pero sigue pulsando: se sigue escuchando.
      final restartDelay = _retryingAfterBusy ? _busyRetryDelay : _segmentRestartDelay;
      _retryingAfterBusy = false;
      Future.delayed(restartDelay, () {
        if (_isHolding) _listenHeldSegment();
      });
    }
  }

  Future<void> _listenHeldSegment() async {
    _segmentFinished = Completer<void>();
    _segmentActive = true;
    try {
      await _speechToText.listen(
        onResult: (SpeechRecognitionResult result) {
          _currentSegment = result.recognizedWords;
          _onPartialTranscript?.call(_transcriptSoFar);
        },
        listenOptions: SpeechListenOptions(
          localeId: _heldLocaleTag.replaceAll('-', '_'),
          listenFor: _heldListenMaximum,
          pauseFor: _heldPauseTolerance,
          partialResults: true,
          cancelOnError: true,
          onDevice: true,
        ),
      );
    } on Exception catch (error) {
      _segmentActive = false;
      _lastError = '$error';
      _lastFailure = '$error';
      final segmentFinished = _segmentFinished;
      if (segmentFinished != null && !segmentFinished.isCompleted) segmentFinished.complete();
    }
  }

  void _resetTranscript(void Function(String partialTranscript) onPartialTranscript) {
    _completedSegments.clear();
    _currentSegment = '';
    _lastError = null;
    _lastFailure = null;
    _onPartialTranscript = onPartialTranscript;
  }

  @override
  Future<bool> startHeldListening({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  }) async {
    // Sin reconocedor local, speech_to_text usaría el del sistema, que puede
    // enviar la voz a un servidor. Por privacidad, en ese caso no se escucha.
    if (!await isOnDeviceAvailable(localeTag)) return false;
    if (!await _ensureEngineReady()) return false;
    _resetTranscript(onPartialTranscript);
    _heldLocaleTag = localeTag;
    _isHolding = true;
    _busyRetries = 0;
    _retryingAfterBusy = false;
    await _listenHeldSegment();
    return _lastError == null;
  }

  @override
  Future<String> stopHeldListening() async {
    _isHolding = false;
    if (!_engineReady) return '';
    await _speechToText.stop();
    await (_segmentFinished?.future ?? Future<void>.value()).timeout(_finalResultWait, onTimeout: () {});
    final transcript = _transcriptSoFar;
    _completedSegments.clear();
    _currentSegment = '';
    return transcript;
  }

  @override
  Future<bool> startShortListening({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  }) async {
    // Misma regla de privacidad que en la escucha mantenida.
    if (!await isOnDeviceAvailable(localeTag)) return false;
    if (!await _ensureEngineReady()) return false;
    _resetTranscript(onPartialTranscript);
    _isHolding = false;
    _segmentActive = true;
    try {
      await _speechToText.listen(
        onResult: (SpeechRecognitionResult result) => onPartialTranscript(result.recognizedWords),
        listenOptions: SpeechListenOptions(
          localeId: localeTag.replaceAll('-', '_'),
          listenFor: _shortListenMaximum,
          pauseFor: _shortPauseTolerance,
          partialResults: true,
          cancelOnError: true,
          onDevice: true,
        ),
      );
      return true;
    } on Exception catch (error) {
      _segmentActive = false;
      debugPrint('Escucha corta: $error');
      return false;
    }
  }

  @override
  Future<void> cancel() async {
    _isHolding = false;
    if (_engineReady && _speechToText.isListening) await _speechToText.cancel();
    // Los avisos de final de una escucha cancelada no deben cerrar la siguiente.
    _segmentActive = false;
  }

  @override
  Future<void> dispose() async {
    await cancel();
    _stoppedCount.dispose();
  }
}

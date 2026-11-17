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
/// reconocer en el dispositivo. Además, todas las escuchas piden `onDevice: true`.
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

  final SpeechToText _speechToText = SpeechToText();
  final ValueNotifier<int> _stoppedCount = ValueNotifier(0);

  bool _engineReady = false;
  bool? _onDeviceAvailable;
  String _description = 'sin comprobar';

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
  String get description => _description;

  @override
  bool get isListening => _speechToText.isListening;

  @override
  ValueListenable<int> get stoppedCount => _stoppedCount;

  String get _transcriptSoFar =>
      [..._completedSegments, _currentSegment].where((segment) => segment.trim().isNotEmpty).join(' ').trim();

  @override
  Future<bool> isOnDeviceAvailable(String localeTag) async {
    final cachedAnswer = _onDeviceAvailable;
    if (cachedAnswer != null) return cachedAnswer;
    if (!Platform.isAndroid) return _onDeviceAvailable = false;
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
      _description =
          'reconocedor local: ${onDevice ? 'sí' : 'no'}'
          '${languageInstalled == null ? '' : ', idioma instalado: ${languageInstalled == true ? 'sí' : 'no'}'}';
      return _onDeviceAvailable = onDevice && languageInstalled != false;
    } on PlatformException catch (error) {
      _description = 'reconocedor local: error ${error.message}';
      return _onDeviceAvailable = false;
    }
  }

  Future<bool> _ensureEngineReady() async {
    if (_engineReady) return true;
    try {
      _engineReady = await _speechToText.initialize(
        onError: (error) {
          debugPrint('Reconocimiento de voz: ${error.errorMsg}');
          _lastError = error.errorMsg;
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
    _stoppedCount.value++;
    if (_currentSegment.trim().isNotEmpty) {
      _completedSegments.add(_currentSegment.trim());
      _currentSegment = '';
    }
    final segmentFinished = _segmentFinished;
    if (segmentFinished != null && !segmentFinished.isCompleted) segmentFinished.complete();
    if (_isHolding && _lastError == null) {
      // El niño ha hecho una pausa, pero sigue pulsando: se sigue escuchando.
      Future.delayed(_segmentRestartDelay, () {
        if (_isHolding) _listenHeldSegment();
      });
    }
  }

  Future<void> _listenHeldSegment() async {
    _segmentFinished = Completer<void>();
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
      _lastError = '$error';
      final segmentFinished = _segmentFinished;
      if (segmentFinished != null && !segmentFinished.isCompleted) segmentFinished.complete();
    }
  }

  void _resetTranscript(void Function(String partialTranscript) onPartialTranscript) {
    _completedSegments.clear();
    _currentSegment = '';
    _lastError = null;
    _onPartialTranscript = onPartialTranscript;
  }

  @override
  Future<bool> startHeldListening({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  }) async {
    if (!await _ensureEngineReady()) return false;
    _resetTranscript(onPartialTranscript);
    _heldLocaleTag = localeTag;
    _isHolding = true;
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
    if (!await _ensureEngineReady()) return false;
    _resetTranscript(onPartialTranscript);
    _isHolding = false;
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
      debugPrint('Escucha corta: $error');
      return false;
    }
  }

  @override
  Future<void> cancel() async {
    _isHolding = false;
    if (_engineReady && _speechToText.isListening) await _speechToText.cancel();
  }

  @override
  Future<void> dispose() async {
    await cancel();
    _stoppedCount.dispose();
  }
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [VoiceRecorder] con el plugin `record`.

/// Implementación de [VoiceRecorder] con el plugin `record`.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../domain/models/permission_outcome.dart';
import '../../domain/models/recorded_audio.dart';
import '../../domain/ports/voice_recorder.dart';
import 'permission_requester.dart';
import 'temporary_files.dart';

/// Micrófono del móvil.
///
/// Privacidad: el audio se lee en memoria y el fichero se borra en el acto.
class DeviceVoiceRecorder implements VoiceRecorder {
  /// Frecuencia de muestreo que espera el modelo para el audio.
  static const int _sampleRateHertz = 16000;

  /// Cada cuánto se mide el volumen para animar la oreja.
  static const Duration _levelSamplingInterval = Duration(milliseconds: 80);

  /// Rango de decibelios que se traduce a un nivel entre 0 y 1.
  static const double _silenceDecibels = -50;

  final AudioRecorder _recorder = AudioRecorder();
  final ValueNotifier<double> _inputLevel = ValueNotifier(0);
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  String? _recordingPath;
  DateTime? _recordingStartedAt;

  @override
  ValueListenable<double> get inputLevel => _inputLevel;

  @override
  Future<PermissionOutcome> ensurePermission() => PermissionRequester.ensure(Permission.microphone);

  @override
  Future<void> start() async {
    final temporaryDirectory = await getTemporaryDirectory();
    final recordingPath =
        '${temporaryDirectory.path}/${TemporaryFiles.recordingPrefix}${DateTime.now().millisecondsSinceEpoch}.wav';
    _recordingPath = recordingPath;
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: _sampleRateHertz,
        numChannels: 1,
        autoGain: true,
        noiseSuppress: true,
      ),
      path: recordingPath,
    );
    _recordingStartedAt = DateTime.now();
    _amplitudeSubscription = _recorder.onAmplitudeChanged(_levelSamplingInterval).listen((amplitude) {
      _inputLevel.value = ((amplitude.current - _silenceDecibels) / -_silenceDecibels).clamp(0.0, 1.0);
    });
  }

  Future<void> _stopLevelSampling() async {
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    _inputLevel.value = 0;
  }

  @override
  Future<RecordedAudio?> stop() async {
    await _stopLevelSampling();
    final reportedPath = await _recorder.stop();
    final startedAt = _recordingStartedAt;
    final recordingPath = reportedPath ?? _recordingPath;
    _recordingStartedAt = null;
    _recordingPath = null;
    if (recordingPath == null) return null;

    final recordingFile = File(recordingPath);
    if (!await recordingFile.exists()) return null;
    final wavBytes = await recordingFile.readAsBytes();
    unawaited(TemporaryFiles.deleteQuietly(recordingPath));
    final duration = startedAt == null ? Duration.zero : DateTime.now().difference(startedAt);
    return RecordedAudio(wavBytes: wavBytes, duration: duration);
  }

  @override
  Future<void> cancel() async {
    await _stopLevelSampling();
    try {
      // `cancel` también borra el fichero.
      await _recorder.cancel();
    } on Exception catch (error) {
      debugPrint('Cancelación de la grabación: $error');
    }
    _recordingPath = null;
    _recordingStartedAt = null;
  }

  @override
  Future<void> dispose() async {
    await cancel();
    await _recorder.dispose();
    _inputLevel.dispose();
  }
}

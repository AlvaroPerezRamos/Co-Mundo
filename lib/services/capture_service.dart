import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

enum PermissionOutcome { granted, denied, blocked }

/// Cámara (el "ojito") y micrófono (la "orejita").
///
/// Privacidad: fotos y audios viven en memoria. Los ficheros temporales que
/// crean los plugins se leen y se borran en el acto.
class CaptureService {
  CameraController? _camera;
  final AudioRecorder _recorder = AudioRecorder();
  String? _recordingPath;
  DateTime? _recordingStart;

  CameraController? get camera => _camera;

  /// Nivel de voz 0..1 mientras se graba (anima las ondas de la oreja).
  final ValueNotifier<double> level = ValueNotifier(0);
  StreamSubscription<Amplitude>? _ampSub;

  // ───────────────────────────── Permisos ─────────────────────────────

  Future<PermissionOutcome> ensure(Permission p) async {
    var status = await p.status;
    if (status.isGranted || status.isLimited) return PermissionOutcome.granted;
    if (status.isPermanentlyDenied || status.isRestricted) return PermissionOutcome.blocked;
    status = await p.request();
    if (status.isGranted || status.isLimited) return PermissionOutcome.granted;
    return status.isPermanentlyDenied ? PermissionOutcome.blocked : PermissionOutcome.denied;
  }

  Future<PermissionOutcome> ensureCamera() => ensure(Permission.camera);
  Future<PermissionOutcome> ensureMic() => ensure(Permission.microphone);

  // ───────────────────────────── Cámara ─────────────────────────────

  Future<CameraController> openCamera() async {
    if (_camera?.value.isInitialized ?? false) return _camera!;
    final cams = await availableCameras();
    if (cams.isEmpty) throw StateError('sin cámara');
    final back = cams.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cams.first,
    );
    final controller = CameraController(
      back,
      ResolutionPreset.high, // el modelo redimensiona; buena nitidez para objetos pequeños
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await controller.initialize();
    try {
      await controller.setFlashMode(FlashMode.off);
    } catch (_) {}
    _camera = controller;
    return controller;
  }

  /// Hace la foto y devuelve los bytes JPEG (el fichero temporal se borra).
  Future<Uint8List> takePhoto() async {
    final c = _camera;
    if (c == null || !c.value.isInitialized) throw StateError('cámara cerrada');
    final file = await c.takePicture();
    final bytes = await file.readAsBytes();
    unawaited(_deleteQuietly(file.path));
    return bytes;
  }

  Future<void> closeCamera() async {
    final c = _camera;
    _camera = null;
    await c?.dispose();
  }

  // ───────────────────────────── Micrófono ─────────────────────────────

  /// Graba WAV 16 kHz mono: el formato exacto que espera Gemma para audio.
  Future<void> startRecording() async {
    final dir = await getTemporaryDirectory();
    _recordingPath = '${dir.path}/pregunta_${DateTime.now().millisecondsSinceEpoch}.wav';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
        autoGain: true,
        noiseSuppress: true,
      ),
      path: _recordingPath!,
    );
    _recordingStart = DateTime.now();
    _ampSub = _recorder.onAmplitudeChanged(const Duration(milliseconds: 80)).listen((a) {
      // dBFS (-60..0) → 0..1
      level.value = ((a.current + 50) / 50).clamp(0.0, 1.0);
    });
  }

  /// Para la grabación. Devuelve el WAV en memoria y su duración.
  Future<({Uint8List wav, Duration length})?> stopRecording() async {
    await _ampSub?.cancel();
    _ampSub = null;
    level.value = 0;
    final path = await _recorder.stop();
    final started = _recordingStart;
    _recordingStart = null;
    final p = path ?? _recordingPath;
    _recordingPath = null;
    if (p == null) return null;
    final f = File(p);
    if (!await f.exists()) return null;
    final bytes = await f.readAsBytes();
    unawaited(_deleteQuietly(p));
    final length = started == null ? Duration.zero : DateTime.now().difference(started);
    return (wav: bytes, length: length);
  }

  Future<void> cancelRecording() async {
    await _ampSub?.cancel();
    _ampSub = null;
    level.value = 0;
    try {
      await _recorder.cancel(); // borra el fichero
    } catch (_) {}
    _recordingPath = null;
    _recordingStart = null;
  }

  Future<bool> get isRecording => _recorder.isRecording();

  static Future<void> _deleteQuietly(String path) async {
    try {
      await File(path).delete();
    } catch (_) {}
  }

  /// Limpia restos de sesiones anteriores en el directorio temporal.
  static Future<void> purgeTemp() async {
    try {
      final dir = await getTemporaryDirectory();
      await for (final e in dir.list()) {
        final name = e.uri.pathSegments.isEmpty ? '' : e.uri.pathSegments.last;
        if (e is File &&
            (name.startsWith('pregunta_') || name.startsWith('CAP') || name.endsWith('.jpg'))) {
          await _deleteQuietly(e.path);
        }
      }
    } catch (_) {}
  }

  Future<void> dispose() async {
    await cancelRecording();
    await closeCamera();
    await _recorder.dispose();
    level.dispose();
  }
}

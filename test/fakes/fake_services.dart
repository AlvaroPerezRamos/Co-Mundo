// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Dobles de prueba de los contratos de `domain/ports`.

/// Dobles de prueba de los contratos de `domain/ports`.
///
/// Implementan las interfaces (no heredan de las clases reales), así que no
/// pueden ejecutar por accidente ningún plugin del dispositivo.
library;

import 'package:co_mundo/domain/models/conversation_turn.dart';
import 'package:co_mundo/domain/models/diagram_topic.dart';
import 'package:co_mundo/domain/models/engine_settings.dart';
import 'package:co_mundo/domain/models/face_region.dart';
import 'package:co_mundo/domain/models/permission_outcome.dart';
import 'package:co_mundo/domain/models/recorded_audio.dart';
import 'package:co_mundo/domain/models/voice_option.dart';
import 'package:co_mundo/domain/ports/face_detector.dart';
import 'package:co_mundo/domain/ports/language_model.dart';
import 'package:co_mundo/domain/ports/memory_repository.dart';
import 'package:co_mundo/domain/ports/photo_camera.dart';
import 'package:co_mundo/domain/ports/sound_effects.dart';
import 'package:co_mundo/domain/ports/speech_recognizer.dart';
import 'package:co_mundo/domain/ports/speech_synthesizer.dart';
import 'package:co_mundo/domain/ports/voice_recorder.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Modelo simulado: devuelve respuestas guionizadas palabra a palabra y
/// registra todo lo que recibe.
class FakeLanguageModel implements LanguageModel {
  /// Respuestas que devolverá, en orden. Si se agotan, responde «Vale.».
  final List<String> scriptedReplies = [];

  /// Consultas recibidas.
  final List<ModelQuery> receivedQueries = [];

  /// Instrucciones de sistema de cada conversación abierta.
  final List<String> systemInstructions = [];

  /// Veces que se ha pedido parar la generación.
  int stopCount = 0;

  /// Tokens ocupados que informa el modelo.
  int simulatedContextTokens = 0;

  /// Pausa entre palabras de la respuesta.
  Duration delayBetweenWords = const Duration(milliseconds: 5);

  /// Si es `true`, la siguiente consulta falla.
  bool failNextQuery = false;

  /// Diagramas que el modelo «pedirá» antes de responder, uno por consulta y en orden.
  final List<DiagramTopic> scriptedDiagrams = [];

  /// Si es `true`, la siguiente consulta «llama» a la herramienta `take_photo`.
  bool requestPhotoOnNextQuery = false;

  /// Configuraciones de motor recibidas, en orden.
  final List<EngineSettings> configuredEngines = [];

  bool _conversationOpen = false;
  bool _stopRequested = false;
  EngineSettings _engineSettings = const EngineSettings();

  @override
  String get description => 'modelo simulado';

  @override
  bool get hasConversation => _conversationOpen;

  @override
  int? get usedContextTokens => _conversationOpen ? simulatedContextTokens : null;

  @override
  Future<bool> isInstalled() async => true;

  @override
  Future<void> download({required void Function(int percent) onProgress}) async => onProgress(100);

  @override
  void cancelDownload() {}

  @override
  EngineSettings get engineSettings => _engineSettings;

  @override
  Future<void> load() async {}

  @override
  Future<void> configureEngine(EngineSettings engineSettings) async {
    if (engineSettings == _engineSettings) return;
    _engineSettings = engineSettings;
    configuredEngines.add(engineSettings);
    _conversationOpen = false;
  }

  @override
  Future<void> startConversation(String systemInstruction) async {
    systemInstructions.add(systemInstruction);
    _conversationOpen = true;
    simulatedContextTokens = 300;
  }

  @override
  Future<void> endConversation() async {
    _conversationOpen = false;
  }

  @override
  Stream<String> ask(
    ModelQuery query, {
    void Function(DiagramTopic topic)? onDiagramRequested,
    void Function()? onPhotoRequested,
  }) async* {
    if (!_conversationOpen) throw StateError('No hay conversación abierta');
    receivedQueries.add(query);
    if (failNextQuery) {
      failNextQuery = false;
      throw Exception('Fallo simulado del modelo');
    }
    // Como Gemma 4: la llamada a la herramienta llega antes del texto de la respuesta.
    if (scriptedDiagrams.isNotEmpty) onDiagramRequested?.call(scriptedDiagrams.removeAt(0));
    if (requestPhotoOnNextQuery) {
      requestPhotoOnNextQuery = false;
      onPhotoRequested?.call();
    }
    final reply = scriptedReplies.isEmpty ? 'Vale.' : scriptedReplies.removeAt(0);
    _stopRequested = false;
    for (final word in reply.split(' ')) {
      if (_stopRequested) return;
      await Future<void>.delayed(delayBetweenWords);
      simulatedContextTokens += 2;
      yield '$word ';
    }
  }

  @override
  Future<void> stopGeneration() async {
    stopCount++;
    _stopRequested = true;
  }

  @override
  Future<void> uninstall() async {}
}

/// Voz simulada: guarda todo lo que se «dice».
class FakeSpeechSynthesizer implements SpeechSynthesizer {
  /// Textos dichos, en orden.
  final List<String> spokenTexts = [];

  /// Veces que se ha parado la voz.
  int stopCount = 0;

  /// Voces locales que devuelve [offlineVoices].
  List<VoiceOption> installedVoices = const [];

  /// Voz pedida en la última llamada a [initialize] o [configure].
  String? lastVoiceName;

  /// Veces que se ha llamado a [configure].
  int configureCount = 0;

  final ValueNotifier<bool> _isSpeaking = ValueNotifier(false);
  final ValueNotifier<int> _spokenWordCount = ValueNotifier(0);
  VoidCallback? _onFirstSound;

  @override
  String get description => 'voz simulada';

  @override
  ValueListenable<bool> get isSpeaking => _isSpeaking;

  @override
  ValueListenable<int> get spokenWordCount => _spokenWordCount;

  @override
  Future<List<VoiceOption>> offlineVoices(String localeTag) async => installedVoices;

  @override
  Future<void> initialize({required String localeTag, required double speechRate, String? voiceName}) async {
    lastVoiceName = voiceName;
  }

  @override
  Future<void> configure({required String localeTag, required double speechRate, String? voiceName}) async {
    configureCount++;
    lastVoiceName = voiceName;
  }

  @override
  void notifyOnFirstSound(VoidCallback onFirstSound) => _onFirstSound = onFirstSound;

  @override
  void enqueue(String text) {
    spokenTexts.add(text);
    final firstSoundCallback = _onFirstSound;
    _onFirstSound = null;
    firstSoundCallback?.call();
  }

  @override
  Future<void> say(String text) async => spokenTexts.add(text);

  @override
  Future<void> waitUntilFinished() async {}

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> dispose() async {}
}

/// Reconocedor simulado.
class FakeSpeechRecognizer implements SpeechRecognizer {
  /// Si hay reconocedor local.
  bool onDeviceAvailable = false;

  /// Transcripción que devolverá al soltar la oreja.
  String nextTranscript = '';

  final ValueNotifier<int> _stoppedCount = ValueNotifier(0);

  @override
  String get description => 'reconocedor simulado';

  @override
  bool get isListening => false;

  @override
  ValueListenable<int> get stoppedCount => _stoppedCount;

  @override
  Future<bool> isOnDeviceAvailable(String localeTag) async => onDeviceAvailable;

  @override
  Future<bool> startHeldListening({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  }) async => true;

  @override
  Future<String> stopHeldListening() async => nextTranscript;

  @override
  Future<bool> startShortListening({
    required String localeTag,
    required void Function(String partialTranscript) onPartialTranscript,
  }) async => false;

  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() async {}
}

/// Micrófono simulado.
class FakeVoiceRecorder implements VoiceRecorder {
  /// Grabación que devolverá al parar.
  RecordedAudio? nextRecording;

  final ValueNotifier<double> _inputLevel = ValueNotifier(0);

  @override
  ValueListenable<double> get inputLevel => _inputLevel;

  @override
  Future<PermissionOutcome> ensurePermission() async => PermissionOutcome.granted;

  @override
  Future<void> start() async {}

  @override
  Future<RecordedAudio?> stop() async => nextRecording;

  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() async {}
}

/// Cámara simulada.
class FakePhotoCamera implements PhotoCamera {
  /// Veces que se ha abierto la cámara.
  int openCount = 0;

  @override
  bool get isReady => false;

  @override
  Future<PermissionOutcome> ensurePermission() async => PermissionOutcome.granted;

  @override
  Future<void> open() async {
    openCount++;
  }

  @override
  Widget? buildPreview() => null;

  @override
  Future<Uint8List> takePhoto() async => Uint8List(0);

  @override
  Future<void> close() async {}

  @override
  Future<void> purgeTemporaryFiles() async {}

  @override
  Future<void> dispose() async {}
}

/// Efectos de sonido mudos.
class FakeSoundEffects implements SoundEffects {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> playShutter() async {}

  @override
  Future<void> playCountdownTick() async {}

  @override
  Future<void> playListeningStart() async {}

  @override
  Future<void> dispose() async {}
}

/// Recuerdos en memoria.
class FakeMemoryRepository implements MemoryRepository {
  /// Recuerdos guardados, por identificador de conversación.
  final Map<String, List<ConversationTurn>> savedTurns = {};

  @override
  Future<void> save({
    required String conversationId,
    required Uint8List? photo,
    required List<ConversationTurn> turns,
  }) async {
    savedTurns[conversationId] = turns;
  }

  @override
  Future<int> count() async => savedTurns.length;

  @override
  Future<void> clear() async => savedTurns.clear();
}

/// Detector de caras simulado: devuelve las caras indicadas.
class FakeFaceDetector implements FaceDetector {
  /// Caras que «encontrará» en la siguiente foto.
  List<FaceRegion> facesToReport = const [];

  /// Si es `true`, la detección falla.
  bool failDetection = false;

  @override
  Future<List<FaceRegion>> detectFaces(Uint8List pngBytes, {required int width, required int height}) async {
    if (failDetection) throw Exception('Fallo simulado del detector');
    return facesToReport;
  }

  @override
  Future<void> dispose() async {}
}

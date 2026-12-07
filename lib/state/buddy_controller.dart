// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Orquestador de la experiencia del niño.

/// Orquestador de la experiencia del niño.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/conversation/conversation_service.dart';
import '../application/diagnostics/turn_trace.dart';
import '../application/listening/hearing_strategy.dart';
import '../application/listening/photo_command_listener.dart';
import '../application/media/photo_preparer.dart';
import '../application/media/photo_privacy_filter.dart';
import '../core/config/interaction_timings.dart';
import '../core/config/model_config.dart';
import '../core/language/character_phrases.dart';
import '../domain/models/child_question.dart';
import '../domain/models/engine_settings.dart';
import '../domain/models/permission_outcome.dart';
import '../domain/ports/language_model.dart';
import '../domain/ports/memory_repository.dart';
import '../domain/ports/photo_camera.dart';
import '../domain/ports/sound_effects.dart';
import '../domain/ports/speech_synthesizer.dart';
import '../domain/ports/voice_recorder.dart';
import 'buddy_state.dart';
import 'diagnostics_controller.dart';
import 'providers.dart';
import 'settings_controller.dart';

/// Máquina de estados de la experiencia del niño.
///
/// Solo coordina: decide en qué fase está el personaje y llama a los
/// servicios. La lógica de la conversación vive en [ConversationService] y la
/// forma de escuchar en [HearingStrategy].
///
/// Cada acción nueva (foto, pregunta, interrupción) recibe un identificador.
/// Las operaciones asíncronas comprueban que su identificador sigue siendo el
/// actual antes de cambiar el estado; así una acción antigua nunca pisa a una
/// nueva tras una interrupción.
class BuddyController extends Notifier<BuddyState> {
  late LanguageModel _languageModel;
  late ConversationService _conversation;
  late SpeechSynthesizer _speechSynthesizer;
  late PhotoCamera _photoCamera;
  late VoiceRecorder _voiceRecorder;
  late SoundEffects _soundEffects;
  late MemoryRepository _memoryRepository;
  late HearingStrategySelector _hearingSelector;
  late PhotoCommandListener _photoCommandListener;
  late PhotoPrivacyFilter _photoPrivacyFilter;

  final math.Random _random = math.Random();
  int _currentActionId = 0;
  HearingStrategy? _activeHearing;
  bool _earHeld = false;
  bool _hearingStarted = false;
  DateTime? _pausedAt;

  AppSettings get _settings => ref.read(settingsProvider);
  CharacterPhrases get _phrases => CharacterPhrases.forLanguage(_settings.language);
  DiagnosticsController get _diagnostics => ref.read(diagnosticsProvider.notifier);

  @override
  BuddyState build() {
    _languageModel = ref.read(languageModelProvider);
    _conversation = ref.read(conversationServiceProvider);
    _speechSynthesizer = ref.read(speechSynthesizerProvider);
    _photoCamera = ref.read(photoCameraProvider);
    _voiceRecorder = ref.read(voiceRecorderProvider);
    _soundEffects = ref.read(soundEffectsProvider);
    _memoryRepository = ref.read(memoryRepositoryProvider);
    _hearingSelector = ref.read(hearingStrategySelectorProvider);
    _photoCommandListener = ref.read(photoCommandListenerProvider);
    _photoPrivacyFilter = ref.read(photoPrivacyFilterProvider);

    ref.listen(settingsProvider, _handleSettingsChanged);
    ref.onDispose(() {
      _currentActionId++;
      unawaited(_photoCommandListener.disarm());
    });
    return const BuddyState();
  }

  bool _isCurrent(int actionId) => ref.mounted && actionId == _currentActionId;

  // ─────────────────────────────── Arranque ───────────────────────────────

  /// Prepara la voz, los sonidos y el modelo, y saluda.
  Future<void> wakeUp() async {
    final settings = _settings;
    await _speechSynthesizer.initialize(
      localeTag: settings.language.localeTag,
      speechRate: settings.speechRate,
      voiceName: settings.voiceName,
    );
    await _soundEffects.initialize();
    await _photoCamera.purgeTemporaryFiles();
    // La comprobación del reconocedor local abre y cierra una sesión del
    // sistema; se hace ahora para que no choque con la primera pulsación.
    unawaited(_hearingSelector.prewarm(settings.language.localeTag));
    state = const BuddyState(phase: BuddyPhase.waking);
    try {
      await _languageModel.load();
    } catch (error) {
      // Aunque falle, el personaje sigue siendo amable: se reintentará al preguntar.
      debugPrint('Carga del modelo: $error');
    }
    if (!ref.mounted) return;
    await _greet();
  }

  Future<void> _greet() async {
    state = state.copyWith(phase: BuddyPhase.idle, characterLine: _phrases.greeting);
    await _speechSynthesizer.say(_phrases.greeting);
    _armPhotoCommand();
  }

  // ─────────────────────────────── El ojo ───────────────────────────────

  /// Abre la cámara, hace la cuenta atrás, hace la foto y empieza un tema nuevo.
  Future<void> tapEye() async {
    if (state.phase == BuddyPhase.looking || state.phase == BuddyPhase.waking) return;
    final actionId = await _interruptCurrentAction();
    unawaited(HapticFeedback.mediumImpact());

    final permission = await _photoCamera.ensurePermission();
    if (permission != PermissionOutcome.granted) {
      await _sayCharacterLine(_phrases.cameraBlocked);
      return;
    }

    final trace = _diagnostics.begin(kind: TurnKind.photo)..engine = _languageModel.engineSettings;
    state = state.copyWith(
      phase: BuddyPhase.looking,
      cameraReady: false,
      countdown: () => null,
      characterLine: '',
      answer: '',
      diagram: () => null,
    );
    try {
      await _photoCamera.open();
      if (!_isCurrent(actionId)) return;
      state = state.copyWith(cameraReady: true);
      await Future<void>.delayed(InteractionTimings.eyelidOpening);

      for (var number = 3; number >= 1; number--) {
        if (!_isCurrent(actionId)) return;
        state = state.copyWith(countdown: () => number);
        unawaited(_soundEffects.playCountdownTick());
        unawaited(_speechSynthesizer.say(_phrases.countdownNumber(number)));
        await Future<void>.delayed(InteractionTimings.countdownStep);
      }
      if (!_isCurrent(actionId)) return;
      state = state.copyWith(countdown: () => null);

      final photoBytes = await _photoCamera.takePhoto();
      unawaited(_soundEffects.playShutter());
      unawaited(HapticFeedback.heavyImpact());
      state = state.copyWith(flashCount: state.flashCount + 1, answer: '', heardTranscript: '');
      await Future<void>.delayed(InteractionTimings.afterShutter);
      await _photoCamera.close();

      // La foto original se descarta aquí: a partir de este punto solo existe
      // la versión recortada y con las caras pixeladas, que es la que ve el
      // modelo, se muestra en pantalla y se guarda en los recuerdos.
      final preparedPhoto = await PhotoPreparer.prepareForModel(photoBytes);
      final privatePhoto = await _photoPrivacyFilter.protect(preparedPhoto, sidePixels: ModelConfig.imageSidePixels);
      state = state.copyWith(photo: () => privatePhoto.pngBytes);
      await _conversation.startPhotoTopic(privatePhoto.pngBytes);
      trace
        ..facesHidden = privatePhoto.hiddenFaces
        ..faceDetectionFailed = privatePhoto.detectionFailed
        ..totalMilliseconds = trace.elapsedMilliseconds
        ..outcome = TurnOutcome.correct;
      _diagnostics.refresh();
      // El modelo empieza a mirar la foto mientras el niño piensa qué preguntar.
      unawaited(_preparePhotoInBackground());

      if (!_isCurrent(actionId)) return;
      state = state.copyWith(phase: BuddyPhase.idle, cameraReady: false);
      await _sayCharacterLine(_phrases.afterPhoto(hiddenFaces: privatePhoto.hiddenFaces));
    } catch (error) {
      debugPrint('Cámara: $error');
      trace.outcome = TurnOutcome.cameraError;
      _diagnostics.refresh();
      await _photoCamera.close();
      if (!_isCurrent(actionId)) return;
      state = state.copyWith(phase: BuddyPhase.idle, cameraReady: false, countdown: () => null);
      await _sayCharacterLine(_phrases.cameraFailed);
    }
  }

  // ─────────────────────────────── La oreja ───────────────────────────────

  /// El niño pone el dedo en la oreja: se interrumpe lo que hubiera y se escucha.
  Future<void> earDown() async {
    if (state.phase == BuddyPhase.waking || state.phase == BuddyPhase.looking) return;
    _earHeld = true;
    _hearingStarted = false;
    final actionId = await _interruptCurrentAction();
    unawaited(HapticFeedback.selectionClick());

    final permission = await _voiceRecorder.ensurePermission();
    if (permission != PermissionOutcome.granted) {
      _earHeld = false;
      await _sayCharacterLine(_phrases.microphoneBlocked);
      return;
    }
    // El diálogo de permisos puede haberse quedado con el gesto: si ya soltó, no se escucha.
    if (!_earHeld || !_isCurrent(actionId)) return;

    final settings = _settings;
    final hearing = await _hearingSelector.select(
      localeTag: settings.language.localeTag,
      preference: settings.hearingPreference,
    );
    _activeHearing = hearing;
    state = state.copyWith(phase: BuddyPhase.listening, heardTranscript: '', characterLine: '', answer: '');
    unawaited(_soundEffects.playListeningStart());
    // Pequeña pausa para que el sonido de aviso no se grabe.
    await Future<void>.delayed(InteractionTimings.listeningCueGap);
    if (!_isCurrent(actionId)) return;

    final started = await hearing.start(
      localeTag: settings.language.localeTag,
      onPartialTranscript: (partialTranscript) {
        if (_isCurrent(actionId)) state = state.copyWith(heardTranscript: partialTranscript);
      },
    );
    if (!started) {
      if (hearing.producesLiveTranscript) _hearingSelector.reportOnDeviceRecognitionFailure();
      _earHeld = false;
      _activeHearing = null;
      state = state.copyWith(phase: BuddyPhase.idle);
      await _sayCharacterLine(_phrases.notHeard);
      return;
    }
    _hearingStarted = true;
    // Si soltó mientras arrancaba la escucha, se termina ahora.
    if (!_earHeld) await earUp();
  }

  /// El niño levanta el dedo. Con [cancelled] (arrastró el dedo fuera de la
  /// oreja) se descarta la pregunta.
  Future<void> earUp({bool cancelled = false}) async {
    if (!_earHeld && !_hearingStarted) return;
    _earHeld = false;
    // Si la escucha aún no ha arrancado, earDown terminará el trabajo.
    if (!_hearingStarted) return;
    _hearingStarted = false;
    final hearing = _activeHearing;
    _activeHearing = null;
    if (hearing == null) return;

    if (cancelled) {
      await hearing.cancel();
      state = state.copyWith(phase: BuddyPhase.idle, heardTranscript: '');
      await _sayCharacterLine(_phrases.questionDiscarded);
      return;
    }

    final trace = _diagnostics.begin(kind: TurnKind.voice, hearingMethod: hearing.method)
      ..engine = _languageModel.engineSettings;
    final hearingResult = await hearing.finish();
    trace.transcriptMilliseconds = trace.elapsedMilliseconds;
    switch (hearingResult) {
      case PressTooShort():
        trace.outcome = TurnOutcome.pressTooShort;
        _diagnostics.refresh();
        state = state.copyWith(phase: BuddyPhase.idle);
        await _sayCharacterLine(_phrases.holdLonger);
      case NothingHeard():
        trace.outcome = TurnOutcome.notHeard;
        _diagnostics.refresh();
        state = state.copyWith(phase: BuddyPhase.idle);
        await _sayCharacterLine(_phrases.notHeard);
      case QuestionHeard(:final question, :final transcript):
        trace.transcript = transcript;
        if (transcript.isNotEmpty && _phrases.isPhotoCommand(transcript)) {
          trace.outcome = TurnOutcome.photoCommand;
          _diagnostics.refresh();
          state = state.copyWith(phase: BuddyPhase.idle, heardTranscript: '');
          await tapEye();
          return;
        }
        await _answer(question, trace);
    }
  }

  /// Pregunta escrita desde el diagnóstico. Sigue el mismo camino que la voz.
  Future<void> askTyped(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) return;
    await _interruptCurrentAction();
    final trace = _diagnostics.begin(kind: TurnKind.typed, hearingMethod: HearingMethod.typedText)
      ..transcript = trimmedText
      ..transcriptMilliseconds = 0;
    await _answer(TextQuestion(trimmedText), trace);
  }

  // ─────────────────────────────── Respuesta ───────────────────────────────

  Future<void> _answer(ChildQuestion question, TurnTrace trace) async {
    final actionId = _currentActionId;
    trace.engine = _languageModel.engineSettings;
    state = state.copyWith(phase: BuddyPhase.thinking, answer: '', characterLine: '', diagram: () => null);

    // Reacción inmediata para que el niño sepa que se le ha oído.
    final reactions = _phrases.thinkingReactions;
    _speechSynthesizer.notifyOnFirstSound(() => trace.reactionMilliseconds ??= trace.elapsedMilliseconds);
    _speechSynthesizer.enqueue(reactions[_random.nextInt(reactions.length)]);

    var firstAnswerChunk = true;
    final result = await _conversation.answer(
      question: question,
      language: _settings.language,
      childAge: _settings.effectiveChildAge,
      isStillWanted: () => _isCurrent(actionId),
      onTurnPrepared: (preparedTurn) {
        trace
          ..prompt = preparedTurn.prompt
          ..imageSent = preparedTurn.imageSent
          ..startedNewConversation = preparedTurn.startedNewConversation
          ..contextTokensBefore = preparedTurn.contextTokensBefore
          ..photoWaitMilliseconds = preparedTurn.photoWaitMilliseconds;
      },
      onFirstToken: () => trace.firstTokenMilliseconds = trace.elapsedMilliseconds,
      onDiagramRequested: (topic) {
        trace.diagram = topic;
        if (_isCurrent(actionId)) state = state.copyWith(diagram: () => topic);
      },
      onSpeakableChunk: (chunk, visibleAnswer) {
        if (firstAnswerChunk) {
          firstAnswerChunk = false;
          _speechSynthesizer.notifyOnFirstSound(() => trace.firstAnswerSoundMilliseconds ??= trace.elapsedMilliseconds);
        }
        _speechSynthesizer.enqueue(chunk);
        state = state.copyWith(phase: BuddyPhase.answering, answer: visibleAnswer);
      },
    );
    trace
      ..rawAnswer = result.rawAnswer
      ..spokenAnswer = result.visibleAnswer
      ..blockedSentences = result.blockedSentences;

    switch (result.outcome) {
      case AnswerOutcome.interrupted:
        trace.outcome = TurnOutcome.interrupted;
        _diagnostics.refresh();
      case AnswerOutcome.failed:
        trace.outcome = TurnOutcome.modelError;
        _diagnostics.refresh();
        if (!_isCurrent(actionId)) return;
        state = state.copyWith(phase: BuddyPhase.idle, answer: '');
        await _sayCharacterLine(question is AudioQuestion ? _phrases.notHeard : _phrases.confused);
      case AnswerOutcome.answered when result.photoRequested:
        // El niño pidió la foto y el modelo lo entendió (por ejemplo, con la
        // pregunta como audio, donde la app no puede buscar la orden en el texto).
        await _speechSynthesizer.waitUntilFinished();
        trace
          ..totalMilliseconds = trace.elapsedMilliseconds
          ..outcome = TurnOutcome.photoCommand;
        _diagnostics.refresh();
        if (!_isCurrent(actionId)) return;
        state = state.copyWith(phase: BuddyPhase.idle, answer: '');
        await tapEye();
      case AnswerOutcome.answered:
        state = state.copyWith(phase: BuddyPhase.answering, answer: result.visibleAnswer);
        _saveMemoryIfEnabled();
        await _speechSynthesizer.waitUntilFinished();
        trace
          ..totalMilliseconds = trace.elapsedMilliseconds
          ..outcome = TurnOutcome.correct;
        _diagnostics.refresh();
        if (!_isCurrent(actionId)) return;
        state = state.copyWith(phase: BuddyPhase.idle);
        _armPhotoCommand();
    }
  }

  void _saveMemoryIfEnabled() {
    if (!_settings.saveMemories) return;
    unawaited(
      _memoryRepository.save(
        conversationId: _conversation.conversationId,
        photo: state.photo,
        turns: _conversation.turns,
      ),
    );
  }

  // ─────────────────────────────── Interrupciones ───────────────────────────────

  /// Botón de parar o toque en el personaje mientras piensa o habla.
  Future<void> hush() async {
    if (!state.isBusy && !_speechSynthesizer.isSpeaking.value) return;
    unawaited(HapticFeedback.mediumImpact());
    await _interruptCurrentAction();
    state = state.copyWith(phase: BuddyPhase.idle);
    await _sayCharacterLine(_phrases.interrupted);
  }

  /// Corta todo lo que esté pasando (voz, generación, escucha y cámara) y
  /// devuelve el identificador de la nueva acción.
  Future<int> _interruptCurrentAction() async {
    final actionId = ++_currentActionId;
    await _photoCommandListener.disarm();
    final activeHearing = _activeHearing;
    _activeHearing = null;
    await activeHearing?.cancel();
    await _speechSynthesizer.stop();
    await _conversation.interrupt();
    if (state.phase == BuddyPhase.looking) {
      await _photoCamera.close();
      state = state.copyWith(cameraReady: false, countdown: () => null);
    }
    return actionId;
  }

  // ─────────────────────────────── «¡Saca la foto!» ───────────────────────────────

  void _armPhotoCommand() {
    final settings = _settings;
    if (!settings.handsFree) return;
    final phrases = _phrases;
    _photoCommandListener.arm(
      localeTag: settings.language.localeTag,
      isPhotoCommand: phrases.isPhotoCommand,
      onPhotoCommand: () => unawaited(tapEye()),
      canListen: () => ref.mounted && state.phase == BuddyPhase.idle && !_speechSynthesizer.isSpeaking.value,
    );
  }

  // ─────────────────────────────── Ciclo de vida y privacidad ───────────────────────────────

  /// La app pasa a segundo plano: se corta todo.
  Future<void> onPaused() async {
    _pausedAt = DateTime.now();
    _earHeld = false;
    _hearingStarted = false;
    await _interruptCurrentAction();
    if (state.phase != BuddyPhase.waking) {
      state = state.copyWith(phase: BuddyPhase.idle, countdown: () => null, cameraReady: false);
    }
  }

  /// La app vuelve a primer plano: si ha pasado mucho tiempo, sesión nueva.
  Future<void> onResumed() async {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (state.phase == BuddyPhase.waking || pausedAt == null) return;
    if (DateTime.now().difference(pausedAt) > InteractionTimings.sessionTimeout) {
      await _startNewSession();
      await _greet();
    }
  }

  /// El niño toca el diagrama para cerrarlo.
  void closeDiagram() => state = state.copyWith(diagram: () => null);

  /// Zona de padres → «Borrar historial».
  Future<void> forgetEverything() async {
    await _interruptCurrentAction();
    await _startNewSession();
    await _memoryRepository.clear();
  }

  /// Olvida la foto y la conversación (privacidad).
  Future<void> _startNewSession() async {
    await _conversation.forget();
    _hearingSelector.resetSession();
    _photoCommandListener.resetSession();
    state = BuddyState(phase: BuddyPhase.idle, flashCount: state.flashCount);
  }

  /// Coloca una foto como si se hubiera hecho con el ojo (solo para tests).
  @visibleForTesting
  Future<void> setPhotoForTesting(Uint8List photo) async {
    state = state.copyWith(phase: BuddyPhase.idle, photo: () => photo);
    await _conversation.startPhotoTopic(photo);
  }

  // ─────────────────────────────── Ajustes ───────────────────────────────

  void _handleSettingsChanged(AppSettings? previous, AppSettings next) {
    final voiceChanged =
        previous?.language != next.language ||
        previous?.speechRate != next.speechRate ||
        previous?.voiceName != next.voiceName;
    if (voiceChanged) {
      unawaited(
        _speechSynthesizer.configure(
          localeTag: next.language.localeTag,
          speechRate: next.speechRate,
          voiceName: next.voiceName,
        ),
      );
    }
    final instructionChanged =
        previous?.language != next.language || previous?.effectiveChildAge != next.effectiveChildAge;
    if (instructionChanged) {
      // La instrucción de sistema depende del idioma y de la edad: hace falta conversación nueva.
      unawaited(_restartConversationForNewInstruction());
    }
    if (previous != null && previous.engineSettings != next.engineSettings) {
      unawaited(_applyEngineSettings(next.engineSettings));
    }
  }

  /// Abre una conversación nueva sobre la misma foto, sin el historial (que
  /// está en otro idioma o nivel), y vuelve a enviar la foto al modelo.
  Future<void> _restartConversationForNewInstruction() async {
    await _conversation.restartKeepingPhoto(keepTurns: false);
    if (ref.mounted) await _preparePhotoInBackground();
  }

  /// Recarga el modelo con otra configuración de motor (CPU o GPU).
  ///
  /// Mientras carga, el personaje está «despertándose» y no acepta preguntas.
  Future<void> _applyEngineSettings(EngineSettings engineSettings) async {
    await _interruptCurrentAction();
    await _conversation.restartKeepingPhoto();
    await _languageModel.configureEngine(engineSettings);
    if (!ref.mounted) return;
    state = state.copyWith(phase: BuddyPhase.waking, characterLine: _phrases.waking, answer: '');
    try {
      await _languageModel.load();
    } catch (error) {
      // Si la combinación no funciona en este móvil, se verá al preguntar y en el diagnóstico.
      debugPrint('Carga del modelo con el motor nuevo: $error');
    }
    if (!ref.mounted) return;
    state = state.copyWith(phase: BuddyPhase.idle, characterLine: '');
    await _preparePhotoInBackground();
  }

  /// Hace que el modelo procese la foto actual en segundo plano y lo registra
  /// en el diagnóstico. No hace nada si no hay foto pendiente.
  Future<void> _preparePhotoInBackground() async {
    if (!_conversation.photoPendingForModel) return;
    final trace = _diagnostics.begin(kind: TurnKind.photoPreparation)..engine = _languageModel.engineSettings;
    final photoPrepared = await _conversation.preparePhoto(
      language: _settings.language,
      childAge: _settings.effectiveChildAge,
    );
    if (!ref.mounted) return;
    if (photoPrepared) trace.totalMilliseconds = trace.elapsedMilliseconds;
    trace.outcome = photoPrepared ? TurnOutcome.correct : TurnOutcome.cancelled;
    _diagnostics.refresh();
  }

  // ─────────────────────────────── Frases del personaje ───────────────────────────────

  /// Muestra y dice una frase propia del personaje.
  Future<void> _sayCharacterLine(String text) async {
    final actionId = _currentActionId;
    state = state.copyWith(characterLine: text, answer: '');
    await _speechSynthesizer.say(text);
    if (_isCurrent(actionId) && state.phase == BuddyPhase.idle) _armPhotoCommand();
  }
}

/// Estado y acciones de la experiencia del niño.
final buddyProvider = NotifierProvider<BuddyController, BuddyState>(BuddyController.new);

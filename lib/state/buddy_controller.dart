import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../services/capture_service.dart';
import 'providers.dart';
import 'settings_controller.dart';

/// Fases de la experiencia. La UI se dibuja solo a partir de esto.
enum Phase {
  /// Cargando el modelo: el personaje "se despierta".
  waking,

  /// Esperando: respira, parpadea.
  idle,

  /// El ojito está abierto: visor + cuenta atrás + foto.
  looking,

  /// La orejita escucha (botón mantenido).
  listening,

  /// El modelo genera la respuesta (aún sin texto).
  thinking,

  /// Hay respuesta: el texto aparece en la burbuja y el personaje habla.
  answering,
}

class BuddyState {
  const BuddyState({
    this.phase = Phase.waking,
    this.countdown,
    this.flash = 0,
    this.photo,
    this.answer = '',
    this.heard = '',
    this.cameraReady = false,
    this.line = '',
  });

  final Phase phase;
  final int? countdown; // 3, 2, 1 durante la foto
  final int flash; // se incrementa en cada foto → dispara el destello
  final Uint8List? photo; // el "recuerdo" actual (solo en memoria)
  final String answer; // respuesta del modelo (streaming)
  final String heard; // transcripción parcial (modo respaldo)
  final bool cameraReady;
  final String line; // frase amable que está diciendo el personaje (no del modelo)

  bool get busy => phase == Phase.thinking || phase == Phase.answering;

  BuddyState copyWith({
    Phase? phase,
    int? Function()? countdown,
    int? flash,
    Uint8List? Function()? photo,
    String? answer,
    String? heard,
    bool? cameraReady,
    String? line,
  }) =>
      BuddyState(
        phase: phase ?? this.phase,
        countdown: countdown != null ? countdown() : this.countdown,
        flash: flash ?? this.flash,
        photo: photo != null ? photo() : this.photo,
        answer: answer ?? this.answer,
        heard: heard ?? this.heard,
        cameraReady: cameraReady ?? this.cameraReady,
        line: line ?? this.line,
      );
}

class BuddyController extends Notifier<BuddyState> {
  int _turn = 0; // cada interrupción/acción nueva invalida la anterior
  bool _imageNeeded = false; // la foto aún no ha llegado al modelo (o se perdió)
  bool _audioFailedThisSession = false;
  Future<void>? _generation;
  String _conversationId = '';
  final List<Map<String, String>> _turns = [];
  bool _hotwordOn = false;
  DateTime _hotwordUntil = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _pausedAt;

  Settings get _settings => ref.read(settingsProvider);
  Phrases get _phrases => Phrases.of(_settings.lang);

  @override
  BuddyState build() {
    final voice = ref.read(voiceServiceProvider);
    voice.sttStopped.addListener(_onSttStopped);
    ref.onDispose(() {
      voice.sttStopped.removeListener(_onSttStopped);
      _clearSession();
    });
    // Ajustes de voz en vivo desde la zona de padres.
    ref.listen(settingsProvider, (prev, next) {
      if (prev?.lang != next.lang || prev?.speechRate != next.speechRate) {
        voice.configure(lang: next.lang, rate: next.speechRate);
      }
      if (prev?.lang != next.lang) {
        // La instrucción de sistema cambia de idioma: conversación nueva.
        _imageNeeded = state.photo != null;
        ref.read(modelServiceProvider).endConversation();
      }
    });
    return const BuddyState();
  }

  // ─────────────────────────────── Arranque ───────────────────────────────

  Future<void> wakeUp() async {
    final s = _settings;
    final voice = ref.read(voiceServiceProvider);
    await voice.init(lang: s.lang, rate: s.speechRate);
    await CaptureService.purgeTemp();
    state = const BuddyState(phase: Phase.waking);
    try {
      await ref.read(modelServiceProvider).load();
    } catch (e) {
      debugPrint('load: $e');
      // Ni con fallo técnico: el personaje sigue amable. Se reintentará al preguntar.
    }
    await _greet();
  }

  Future<void> _greet() async {
    state = state.copyWith(phase: Phase.idle, line: _phrases.hello);
    await _say(_phrases.hello);
    _armHotword();
  }

  // ─────────────────────────────── El ojito ───────────────────────────────

  Future<void> tapEye() async {
    if (state.phase == Phase.looking || state.phase == Phase.waking) return;
    final turn = await _interrupt(silent: true);
    HapticFeedback.mediumImpact();
    final capture = ref.read(captureServiceProvider);

    final perm = await capture.ensureCamera();
    if (perm != PermissionOutcome.granted) {
      await _sayLine(_phrases.cameraBlocked);
      return;
    }

    state = state.copyWith(phase: Phase.looking, cameraReady: false, countdown: () => null, line: '');
    try {
      await capture.openCamera();
      if (turn != _turn) return;
      state = state.copyWith(cameraReady: true);
      await Future.delayed(const Duration(milliseconds: 700)); // párpado abriéndose

      final sound = ref.read(soundServiceProvider);
      final voice = ref.read(voiceServiceProvider);
      for (var n = 3; n >= 1; n--) {
        if (turn != _turn) return;
        state = state.copyWith(countdown: () => n);
        sound.tic();
        unawaited(voice.say(_phrases.count(n)));
        await Future.delayed(const Duration(milliseconds: 950));
      }
      if (turn != _turn) return;
      state = state.copyWith(countdown: () => null);

      final bytes = await ref.read(captureServiceProvider).takePhoto();
      sound.pah();
      HapticFeedback.heavyImpact();
      state = state.copyWith(flash: state.flash + 1, photo: () => bytes, answer: '', heard: '');
      await Future.delayed(const Duration(milliseconds: 450));
      await capture.closeCamera();

      // Foto nueva = conversación nueva con contexto limpio.
      _newConversationId();
      _imageNeeded = true;
      unawaited(ref.read(modelServiceProvider).endConversation());

      if (turn != _turn) return;
      state = state.copyWith(phase: Phase.idle, cameraReady: false);
      await _sayLine(_phrases.photoTaken);
    } catch (e) {
      debugPrint('cámara: $e');
      await capture.closeCamera();
      state = state.copyWith(phase: Phase.idle, cameraReady: false, countdown: () => null);
      await _sayLine(_phrases.cameraFailed);
    }
  }

  // ─────────────────────────────── La orejita ───────────────────────────────

  bool _earHeld = false;
  bool _earStarted = false;

  /// Dedo en la oreja. Si estaba hablando/pensando, se interrumpe al momento.
  Future<void> earDown() async {
    if (state.phase == Phase.waking || state.phase == Phase.looking) return;
    _earHeld = true;
    _earStarted = false;
    final turn = await _interrupt(silent: true);
    HapticFeedback.selectionClick();

    final capture = ref.read(captureServiceProvider);
    final perm = await capture.ensureMic();
    if (perm != PermissionOutcome.granted) {
      _earHeld = false;
      await _sayLine(_phrases.micBlocked);
      return;
    }
    // El diálogo de permisos pudo "robar" el gesto: si ya soltó, no grabamos.
    if (!_earHeld || turn != _turn) return;

    state = state.copyWith(phase: Phase.listening, heard: '', line: '');
    ref.read(soundServiceProvider).plin();
    await Future.delayed(const Duration(milliseconds: 120)); // que el "plin" no se grabe
    try {
      if (_useTranscription) {
        final ok = await ref.read(voiceServiceProvider).startListening(
              onPartial: (t) => state = state.copyWith(heard: t),
            );
        if (!ok) throw StateError('stt');
      } else {
        await capture.startRecording();
      }
      _earStarted = true;
      if (!_earHeld) await earUp(); // soltó mientras arrancaba
    } catch (e) {
      debugPrint('micro: $e');
      _earHeld = false;
      state = state.copyWith(phase: Phase.idle);
      await _sayLine(_phrases.notHeard);
    }
  }

  /// Dedo fuera. [cancelled] = arrastró el dedo fuera de la oreja (se equivocó).
  Future<void> earUp({bool cancelled = false}) async {
    if (!_earHeld && !_earStarted) return;
    _earHeld = false;
    if (!_earStarted) return; // earDown terminará el trabajo
    _earStarted = false;
    final capture = ref.read(captureServiceProvider);
    final voice = ref.read(voiceServiceProvider);
    final transcribing = _useTranscription;

    if (cancelled) {
      transcribing ? await voice.cancelListening() : await capture.cancelRecording();
      state = state.copyWith(phase: Phase.idle, heard: '');
      await _sayLine(_phrases.cancelled);
      return;
    }

    if (transcribing) {
      final text = (await voice.stopListening()).trim();
      if (text.isEmpty) {
        state = state.copyWith(phase: Phase.idle);
        await _sayLine(_phrases.notHeard);
        return;
      }
      if (_phrases.isPhotoCommand(text)) {
        state = state.copyWith(phase: Phase.idle, heard: '');
        await tapEye();
        return;
      }
      await _ask(text: text);
    } else {
      final rec = await capture.stopRecording();
      if (rec == null || rec.length < const Duration(milliseconds: 700)) {
        state = state.copyWith(phase: Phase.idle);
        await _sayLine(_phrases.holdLonger);
        return;
      }
      await _ask(audio: rec.wav);
    }
  }

  bool get _useTranscription => _settings.hearing == HearingMode.transcribe || _audioFailedThisSession;

  /// Pregunta escrita (diagnóstico del adulto). Mismo camino que la voz.
  Future<void> askTyped(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    await _interrupt(silent: true);
    await _ask(text: clean);
  }

  /// Solo para pruebas: coloca una foto como si se hubiera hecho con el ojito.
  @visibleForTesting
  Future<void> debugSetPhoto(Uint8List photo) async {
    _newConversationId();
    _imageNeeded = true;
    await ref.read(modelServiceProvider).endConversation();
    state = state.copyWith(photo: () => photo);
  }

  // ─────────────────────────────── Preguntar al modelo ───────────────────────────────

  Future<void> _ask({String? text, Uint8List? audio}) async {
    final turn = ++_turn;
    // Si había una generación interrumpida, esperar a que el motor la suelte.
    await _generation?.timeout(const Duration(seconds: 3), onTimeout: () {});
    if (turn != _turn) return;

    final model = ref.read(modelServiceProvider);
    final voice = ref.read(voiceServiceProvider);
    final lang = _settings.lang;
    final photo = state.photo;
    final sendImage = photo != null && (_imageNeeded || !model.hasChat);

    state = state.copyWith(phase: Phase.thinking, answer: '', line: '');
    final buffer = StringBuffer();
    var spokenUpTo = 0;
    var failed = false;

    final done = Completer<void>();
    _generation = done.future;
    try {
      if (!model.hasChat) await model.newConversation(lang);
      final prompt = audio != null
          ? _phrases.audioPrompt(withPhoto: photo != null)
          : _phrases.textPrompt(text!, withPhoto: photo != null);
      final stream = model.ask(
        text: prompt,
        imageJpeg: sendImage ? photo : null,
        audioWav: audio,
        lang: lang,
      );
      if (sendImage) _imageNeeded = false;

      await for (final token in stream) {
        if (turn != _turn) break; // interrumpido
        buffer.write(token);
        final shown = _tidy(buffer.toString());
        state = state.copyWith(phase: Phase.answering, answer: shown);
        // Hablar frase a frase en cuanto se completan.
        final cut = _lastSentenceEnd(shown);
        if (cut > spokenUpTo) {
          voice.enqueue(shown.substring(spokenUpTo, cut));
          spokenUpTo = cut;
        }
      }
    } catch (e) {
      debugPrint('modelo: $e');
      failed = true;
    } finally {
      done.complete();
    }
    if (turn != _turn) return;

    final answer = _tidy(buffer.toString());
    if (failed || answer.isEmpty) {
      // El audio directo no funcionó: a partir de ahora, transcribimos.
      if (audio != null) _audioFailedThisSession = true;
      if (photo != null) _imageNeeded = true;
      await model.endConversation(); // contexto limpio para el reintento
      state = state.copyWith(phase: Phase.idle, answer: '');
      await _sayLine(audio != null ? _phrases.notHeard : _phrases.confused);
      return;
    }
    if (spokenUpTo < answer.length) voice.enqueue(answer.substring(spokenUpTo));
    _remember(question: text ?? '(audio)', answer: answer);

    await voice.waitUntilDone();
    if (turn != _turn) return;
    state = state.copyWith(phase: Phase.idle);
    _armHotword();
  }

  static String _tidy(String s) => s.replaceAll(RegExp(r'[*#_`]'), '').replaceAll(RegExp(r'[ \t]+'), ' ').trimLeft();

  static int _lastSentenceEnd(String s) {
    final m = RegExp(r'[.!?…¡¿]?[.!?…](\s|$)').allMatches(s).toList();
    if (m.isEmpty) return 0;
    final last = m.last;
    // Solo cortar si detrás ya viene texto (si no, puede ser "3." de un número).
    return last.end < s.length || s.endsWith(' ') ? last.end : 0;
  }

  // ─────────────────────────────── Interrupciones ───────────────────────────────

  /// Botón ✋ o tocar al personaje mientras habla/piensa.
  Future<void> hush() async {
    if (!state.busy && !ref.read(voiceServiceProvider).speaking.value) return;
    HapticFeedback.mediumImpact();
    await _interrupt(silent: true);
    state = state.copyWith(phase: Phase.idle);
    await _sayLine(_phrases.interrupted);
  }

  /// Corta lo que esté pasando (voz, generación, escucha, cámara).
  /// Devuelve el nuevo número de turno.
  Future<int> _interrupt({required bool silent}) async {
    final turn = ++_turn;
    final voice = ref.read(voiceServiceProvider);
    _hotwordOn = false;
    await voice.cancelListening();
    await voice.stopSpeaking();
    if (_generation != null) {
      await ref.read(modelServiceProvider).stop();
      // Tras parar, el motor olvida la imagen: se reenviará con la siguiente pregunta.
      if (state.photo != null) _imageNeeded = true;
    }
    if (state.phase == Phase.looking) {
      await ref.read(captureServiceProvider).closeCamera();
      state = state.copyWith(cameraReady: false, countdown: () => null);
    }
    return turn;
  }

  // ─────────────────────────────── "¡Saca la foto!" ───────────────────────────────

  /// Escucha manos libres durante un rato tras cada interacción.
  void _armHotword() {
    if (!_settings.handsFree) return;
    _hotwordUntil = DateTime.now().add(const Duration(seconds: 45));
    _startHotword();
  }

  Future<void> _startHotword() async {
    if (state.phase != Phase.idle || !_settings.handsFree) return;
    if (DateTime.now().isAfter(_hotwordUntil)) return;
    final voice = ref.read(voiceServiceProvider);
    if (voice.speaking.value || voice.isListening) return;
    final turn = _turn;
    _hotwordOn = true;
    final ok = await voice.startListening(
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 5),
      onPartial: (t) {
        if (!_hotwordOn || turn != _turn) return;
        if (_phrases.isPhotoCommand(t)) {
          _hotwordOn = false;
          tapEye();
        }
      },
    );
    if (!ok) _hotwordOn = false;
  }

  void _onSttStopped() {
    if (!_hotwordOn) return;
    _hotwordOn = false;
    final turn = _turn;
    Future.delayed(const Duration(milliseconds: 500), () {
      if (turn == _turn) _startHotword();
    });
  }

  // ─────────────────────────────── Ciclo de vida y privacidad ───────────────────────────────

  Future<void> onPaused() async {
    _pausedAt = DateTime.now();
    _earHeld = false;
    await _interrupt(silent: true);
    await ref.read(captureServiceProvider).cancelRecording();
    if (state.phase != Phase.waking) state = state.copyWith(phase: Phase.idle, countdown: () => null);
  }

  Future<void> onResumed() async {
    final away = _pausedAt == null ? Duration.zero : DateTime.now().difference(_pausedAt!);
    _pausedAt = null;
    if (state.phase == Phase.waking) return;
    if (away > const Duration(minutes: 2)) {
      // Sesión nueva: se olvidan foto y conversación.
      _clearSession();
      state = BuddyState(phase: Phase.idle, flash: state.flash);
      await _greet();
    }
  }

  /// Borra de memoria la foto y la conversación (privacidad).
  void _clearSession() {
    _turns.clear();
    _imageNeeded = false;
    _audioFailedThisSession = false;
    ref.read(modelServiceProvider).endConversation();
  }

  /// Zona de padres → "borrar historial".
  Future<void> forgetEverything() async {
    await _interrupt(silent: true);
    _clearSession();
    await ref.read(memoryStoreProvider).clear();
    state = BuddyState(phase: Phase.idle, flash: state.flash);
  }

  void _newConversationId() {
    _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    _turns.clear();
  }

  void _remember({required String question, required String answer}) {
    if (_conversationId.isEmpty) _newConversationId();
    _turns.add({'pregunta': question, 'respuesta': answer});
    if (_settings.saveMemories) {
      ref.read(memoryStoreProvider).save(id: _conversationId, photo: state.photo, turns: List.of(_turns));
    }
  }

  // ─────────────────────────────── Hablar ───────────────────────────────

  Future<void> _say(String text) => ref.read(voiceServiceProvider).say(text);

  /// Frase propia del personaje (no del modelo): se muestra y se dice.
  Future<void> _sayLine(String text) async {
    final turn = _turn;
    state = state.copyWith(line: text, answer: '');
    await _say(text);
    if (turn == _turn && state.phase == Phase.idle) _armHotword();
  }
}

final buddyProvider = NotifierProvider<BuddyController, BuddyState>(BuddyController.new);

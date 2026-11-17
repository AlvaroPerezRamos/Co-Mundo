import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Voz del personaje (TTS) y oído rápido (reconocimiento en el dispositivo).
///
/// Latencia:
/// - Los fragmentos se entregan al motor nativo en cuanto existen y él los
///   encola (QUEUE_ADD): sin viaje de ida y vuelta a Dart ni silencio entre ellos.
/// - Se fuerza una voz LOCAL: sin latencia de red y sin enviar texto fuera.
class VoiceService {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  static const _asrChannel = MethodChannel('ensename/asr');

  /// true mientras suena la voz → la boca se anima.
  final ValueNotifier<bool> speaking = ValueNotifier(false);

  /// Se incrementa en cada palabra pronunciada → "bocados" de la boca.
  final ValueNotifier<int> wordTick = ValueNotifier(0);

  /// Se llama cuando empieza a sonar el primer enunciado tras [markTurnStart].
  void Function()? onFirstSound;
  bool _awaitingFirstSound = false;

  int _pending = 0; // enunciados entregados al motor y aún no terminados
  int _queuedChars = 0;
  Completer<void>? _idle;
  String _lang = 'es-ES';
  String voiceInfo = 'sin elegir';

  Future<void> init({required String lang, required double rate}) async {
    await _tts.awaitSpeakCompletion(false); // no esperar: el motor encola
    if (Platform.isAndroid) {
      try {
        await _tts.setQueueMode(1); // TextToSpeech.QUEUE_ADD
      } catch (_) {}
    }
    await configure(lang: lang, rate: rate);
    _tts.setStartHandler(() {
      speaking.value = true;
      if (_awaitingFirstSound) {
        _awaitingFirstSound = false;
        onFirstSound?.call();
      }
    });
    _tts.setCompletionHandler(_utteranceEnded);
    _tts.setErrorHandler((_) => _utteranceEnded());
    _tts.setCancelHandler(() {});
    _tts.setProgressHandler((_, _, _, _) => wordTick.value++);
  }

  Future<void> configure({required String lang, required double rate}) async {
    _lang = lang;
    try {
      await _tts.setLanguage(lang);
    } catch (e) {
      debugPrint('TTS idioma $lang no disponible: $e');
    }
    await _pickLocalVoice(lang);
    await _tts.setSpeechRate(rate);
    await _tts.setPitch(1.15); // un poco más agudo: suena más tierno
  }

  /// Elige la mejor voz instalada que NO necesita red para [lang].
  Future<void> _pickLocalVoice(String lang) async {
    try {
      final raw = await _tts.getVoices;
      if (raw is! List) return;
      final want = lang.toLowerCase();
      final base = want.split('-').first;
      int q(Map v) => switch ('${v['quality']}') {
            'very high' || '500' || 'premium' => 4,
            'high' || '400' || 'enhanced' => 3,
            'normal' || '300' || 'default' => 2,
            _ => 1,
          };
      int lat(Map v) => switch ('${v['latency']}') {
            'very low' => 3,
            'low' => 2,
            'normal' => 1,
            _ => 0,
          };
      final local = raw.whereType<Map>().where((v) {
        final loc = '${v['locale']}'.toLowerCase().replaceAll('_', '-');
        final net = '${v['network_required']}' == '1';
        final notInstalled = '${v['features']}'.contains('notInstalled');
        return loc.startsWith(base) && !net && !notInstalled;
      }).toList()
        ..sort((a, b) {
          int score(Map v) =>
              ('${v['locale']}'.toLowerCase().replaceAll('_', '-') == want ? 100 : 0) + q(v) * 10 + lat(v);
          return score(b).compareTo(score(a));
        });
      if (local.isEmpty) {
        voiceInfo = 'sin voz local para $lang (motor por defecto)';
        return;
      }
      final v = local.first;
      await _tts.setVoice({'name': '${v['name']}', 'locale': '${v['locale']}'});
      voiceInfo = '${v['name']} · local · calidad ${v['quality']} · latencia ${v['latency'] ?? '?'}';
    } catch (e) {
      voiceInfo = 'error eligiendo voz: $e';
    }
  }

  /// Marca el inicio de un turno: el siguiente sonido dispara [onFirstSound].
  void markTurnStart() => _awaitingFirstSound = true;

  /// Dice una frase propia del personaje y espera a que termine.
  Future<void> say(String text) async {
    await stopSpeaking();
    enqueue(text);
    await waitUntilDone();
  }

  /// Entrega un fragmento al motor nativo, que lo encola tras los anteriores.
  void enqueue(String text) {
    final clean = cleanForSpeech(text);
    if (clean.isEmpty) return;
    _pending++;
    _queuedChars += clean.length;
    _idle ??= Completer<void>();
    speaking.value = true;
    unawaited(_tts.speak(clean).catchError((_) {
      _utteranceEnded();
      return null;
    }));
  }

  void _utteranceEnded() {
    _pending = math.max(0, _pending - 1);
    if (_pending == 0) _finishAll();
  }

  void _finishAll() {
    _pending = 0;
    _queuedChars = 0;
    speaking.value = false;
    _idle?.complete();
    _idle = null;
  }

  /// Completa cuando termina todo lo encolado. Con red de seguridad: si el
  /// motor no avisara del final de algún enunciado, no se queda colgado.
  Future<void> waitUntilDone() {
    final idle = _idle;
    if (idle == null) return Future.value();
    final budget = Duration(milliseconds: 4000 + _queuedChars * 120);
    return idle.future.timeout(budget, onTimeout: _finishAll);
  }

  Future<void> stopSpeaking() async {
    _awaitingFirstSound = false;
    _finishAll();
    try {
      await _tts.stop(); // vacía también la cola nativa
    } catch (_) {}
  }

  /// Quita markdown, emojis y símbolos que el TTS leería en voz alta.
  static String cleanForSpeech(String s) => s
      .replaceAll(RegExp(r'[*_#`~>|\[\]]'), '')
      .replaceAll(RegExp(r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]', unicode: true), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // ───────────────────── Reconocimiento en el dispositivo ─────────────────────

  bool _sttReady = false;
  bool? _onDeviceOk;

  /// ¿Puede reconocerse [lang] DENTRO del móvil? (Si no, la app usa Whisper.)
  Future<bool> onDeviceAsrAvailable(String lang) async {
    if (_onDeviceOk != null) return _onDeviceOk!;
    if (Platform.isIOS) return _onDeviceOk = true; // requiresOnDeviceRecognition o falla
    try {
      final m = Map<String, dynamic>.from(await _asrChannel.invokeMethod('status', {'lang': lang}) as Map);
      final onDevice = m['onDevice'] == true;
      final installed = m['installed'];
      if (onDevice && installed == false && m['supported'] == true) {
        // Pedir al sistema el paquete de voz local (se usará en próximas sesiones).
        unawaited(_asrChannel.invokeMethod('download', {'lang': lang}));
      }
      asrInfo = 'reconocedor local: ${onDevice ? 'sí' : 'no'}'
          '${installed == null ? '' : ', idioma instalado: ${installed == true ? 'sí' : 'no'}'}';
      return _onDeviceOk = onDevice && installed != false;
    } catch (e) {
      asrInfo = 'reconocedor local: error $e';
      return _onDeviceOk = false;
    }
  }

  /// El reconocedor local falló en uso real: no volver a intentarlo esta sesión.
  void markOnDeviceAsrBroken() => _onDeviceOk = false;
  String asrInfo = 'sin comprobar';

  Future<bool> _ensureStt() async {
    if (_sttReady) return true;
    try {
      _sttReady = await _stt.initialize(
        onError: (e) {
          debugPrint('STT error: ${e.errorMsg}');
          _lastError = e.errorMsg;
          _segmentEnded();
        },
        onStatus: (s) {
          if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) _segmentEnded();
        },
      );
    } catch (e) {
      debugPrint('STT init: $e');
      _sttReady = false;
    }
    return _sttReady;
  }

  bool get isListening => _stt.isListening;

  /// Se incrementa cada vez que el reconocedor deja de escuchar.
  final ValueNotifier<int> sttStopped = ValueNotifier(0);

  // Escucha "mantenida": mientras el dedo esté en la oreja, si el reconocedor
  // corta por una pausa, se vuelve a abrir y se concatenan los trozos.
  bool _holding = false;
  final List<String> _segments = [];
  String _current = '';
  String? _lastError;
  Completer<void>? _segmentDone;
  void Function(String)? _onPartial;

  String get _heard => [..._segments, _current].where((s) => s.trim().isNotEmpty).join(' ').trim();
  String? get lastError => _lastError;

  void _segmentEnded() {
    sttStopped.value++;
    if (_current.trim().isNotEmpty) {
      _segments.add(_current.trim());
      _current = '';
    }
    if (!(_segmentDone?.isCompleted ?? true)) _segmentDone!.complete();
    if (_holding && _lastError == null) {
      // Pausa del niño, pero sigue pulsando: seguir escuchando.
      Future.delayed(const Duration(milliseconds: 60), () {
        if (_holding) _listenSegment();
      });
    }
  }

  Future<void> _listenSegment() async {
    _segmentDone = Completer<void>();
    try {
      await _stt.listen(
        onResult: (SpeechRecognitionResult r) {
          _current = r.recognizedWords;
          _onPartial?.call(_heard);
        },
        listenOptions: SpeechListenOptions(
          localeId: _lang.replaceAll('-', '_'),
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 6),
          partialResults: true,
          cancelOnError: true,
          onDevice: true, // privacidad: solo reconocimiento local
        ),
      );
    } catch (e) {
      _lastError = '$e';
      if (!(_segmentDone?.isCompleted ?? true)) _segmentDone!.complete();
    }
  }

  /// API única que usa la app: escucha mantenida (sin duraciones) o
  /// escucha corta de manos libres (con [listenFor]/[pauseFor]).
  Future<bool> startListening({
    Duration? listenFor,
    Duration? pauseFor,
    void Function(String partial)? onPartial,
  }) {
    if (listenFor != null || pauseFor != null) {
      return startHotword(onPartial: onPartial ?? (_) {});
    }
    return startHeldListening(onPartial: onPartial);
  }

  /// Suelta la oreja: devuelve lo entendido.
  Future<String> stopListening() => stopHeldListening();

  /// Empieza a escuchar mientras la oreja esté pulsada.
  Future<bool> startHeldListening({void Function(String partial)? onPartial}) async {
    if (!await _ensureStt()) return false;
    _holding = true;
    _segments.clear();
    _current = '';
    _lastError = null;
    _onPartial = onPartial;
    await _listenSegment();
    return _lastError == null;
  }

  /// Suelta la oreja: devuelve todo lo entendido (espera poco al resultado final).
  Future<String> stopHeldListening() async {
    _holding = false;
    if (!_sttReady) return '';
    await _stt.stop();
    await (_segmentDone?.future ?? Future.value()).timeout(const Duration(milliseconds: 700), onTimeout: () {});
    final text = _heard;
    _segments.clear();
    _current = '';
    return text;
  }

  /// Escucha corta para «¡saca la foto!» (manos libres).
  Future<bool> startHotword({required void Function(String) onPartial}) async {
    if (!await _ensureStt()) return false;
    _holding = false;
    _segments.clear();
    _current = '';
    _lastError = null;
    _onPartial = onPartial;
    await _stt.listen(
      onResult: (r) => onPartial(r.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: _lang.replaceAll('-', '_'),
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
        cancelOnError: true,
        onDevice: true,
      ),
    );
    return true;
  }

  Future<void> cancelListening() async {
    _holding = false;
    if (_sttReady && _stt.isListening) await _stt.cancel();
  }

  void dispose() {
    _tts.stop();
    _stt.cancel();
    speaking.dispose();
    wordTick.dispose();
  }
}

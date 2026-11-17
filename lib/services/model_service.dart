import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

/// Cerebro (visión) y oído (Whisper) del personaje, 100 % en el dispositivo,
/// sobre flutter_edge_ai 2.x con el motor LiteRT-LM.
class ModelService {
  static const _tierKey = 'vision_tier_v2';
  static const _modelIdKey = 'vision_model_id_v2';
  static const _sttKey = 'stt_installed_v2';

  InferenceModel? _model;
  InferenceChat? _chat;
  SpeechRecognizer? _stt;
  String? _sttLang;
  bool _initialized = false;
  VisionTier? _tier;

  bool get hasChat => _chat != null;
  VisionTier? get tier => _tier;

  /// Tokens ocupados en la conversación actual (para el diagnóstico).
  int? get contextTokens => _chat?.currentTokens;

  String get backendInfo => _model == null
      ? 'sin cargar'
      : '${_tier?.name ?? 'modelo'} · ${_model!.activeBackend ?? 'cpu'}';

  Future<void> initialize() async {
    if (_initialized) return;
    // El núcleo no trae motores: se registran el de .litertlm y el de voz.
    await FlutterEdgeAi.initialize(
      inferenceEngines: [const LiteRtLmEngine()],
      sttBackends: [const LiteRtSttBackend()],
    );
    _initialized = true;
  }

  // ───────────────────────── Elección automática del modelo ─────────────────────────

  /// Elige el modelo según la RAM del móvil. Nadie tiene que decidir nada.
  static Future<VisionTier> detectTier() async {
    if (Platform.isAndroid) {
      try {
        final info = await File('/proc/meminfo').readAsLines();
        final line = info.firstWhere((l) => l.startsWith('MemTotal:'));
        final kb = int.parse(RegExp(r'(\d+)').firstMatch(line)!.group(1)!);
        // Un móvil "de 6 GB" reporta ~5,5–5,8 GB al sistema.
        return kb >= 5.4 * 1024 * 1024 ? VisionTier.large : VisionTier.small;
      } catch (_) {
        return VisionTier.small;
      }
    }
    return VisionTier.large; // iOS compatibles: todos ≥ 4 GB y se ejecuta en CPU
  }

  /// Nivel guardado (si ya se descargó) o el recomendado para este móvil.
  Future<VisionTier> plannedTier() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_tierKey);
    return VisionTier.values.where((t) => t.name == saved).firstOrNull ?? await detectTier();
  }

  Future<bool> isInstalled() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_modelIdKey);
    if (id == null || prefs.getBool(_sttKey) != true) return false;
    return FlutterEdgeAi.isModelInstalled(id);
  }

  InferenceInstallationBuilder _visionBuilder(VisionTier tier) => FlutterEdgeAi.installModel(
        modelType: ModelType.general, // plantilla ChatML incluida en el bundle
        fileType: ModelFileType.litertlm, // decide el motor
      ).fromNetwork(tier.url, foreground: true);

  SttInstallationBuilder _sttBuilder() => FlutterEdgeAi.installStt()
      .modelFromNetwork(SttConfig.modelUrl)
      .tokenizerFromNetwork(SttConfig.tokenizerUrl)
      .ofType(SttModelType.whisper);

  /// Descarga visión + oído con un único porcentaje global (0–100).
  /// `install()` es idempotente y reanuda: lo ya descargado no se repite.
  Future<void> download({
    required void Function(int percent) onProgress,
    CancelToken? cancelToken,
  }) async {
    await initialize();
    final tier = await plannedTier();
    final total = tier.sizeBytes + SttConfig.sizeBytes;
    final visionShare = tier.sizeBytes / total;
    var last = -1;
    void report(double fraction) {
      final p = (fraction * 100).clamp(0, 100).floor();
      if (p != last) onProgress(last = p);
    }

    // 1) Oído (pequeño, primero: así falla pronto si no hay red).
    var stt = _sttBuilder().withModelProgress((p) => report((1 - visionShare) * p / 100));
    if (cancelToken != null) stt = stt.withCancelToken(cancelToken);
    await stt.install();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_sttKey, true);

    // 2) Visión.
    var vision = _visionBuilder(tier).withProgress((p) => report((1 - visionShare) + visionShare * p / 100));
    if (cancelToken != null) vision = vision.withCancelToken(cancelToken);
    final installation = await vision.install();
    await prefs.setString(_tierKey, tier.name);
    await prefs.setString(_modelIdKey, installation.modelId);
    onProgress(100);
  }

  // ───────────────────────────── Carga ─────────────────────────────

  Future<void> load() async {
    if (_model != null) return;
    await initialize();
    final tier = await plannedTier();
    _tier = tier;
    // Vuelve a marcarlos activos (no descarga nada si ya están en disco).
    // Si falla (p. ej., sin red), se carga igualmente lo que está activo.
    try {
      await _sttBuilder().install();
      await _visionBuilder(tier).install();
    } catch (e) {
      debugPrint('install al cargar: $e');
    }
    _model = await FlutterEdgeAi.getActiveModel(
      maxTokens: ModelConfig.contextTokens,
      supportImage: true,
      supportAudio: true,
      // Android: GPU (OpenCL) medida como la más rápida para LFM2.5-VL.
      // iOS: Metal falla al crear el motor de esta familia (LiteRT-LM#3129) → CPU.
      preferredBackend: Platform.isIOS ? PreferredBackend.cpu : PreferredBackend.gpu,
    );
    debugPrint('${tier.name} cargado en: ${_model!.activeBackend}');
  }

  // ───────────────────────────── Oído ─────────────────────────────

  /// Transcribe la pregunta (WAV 16 kHz mono) con Whisper en el dispositivo.
  Future<String> transcribe(Uint8List wav, String lang) async {
    await initialize();
    final code = lang.split('-').first; // Whisper: 'es', 'en'
    if (_stt == null || _sttLang != code) {
      await _stt?.close();
      _stt = await FlutterEdgeAi.getActiveStt(language: code);
      _sttLang = code;
    }
    var pcm = pcmFromWav(wav);
    const maxBytes = SttConfig.maxSeconds * 16000 * 2;
    if (pcm.length > maxBytes) pcm = Uint8List.sublistView(pcm, 0, maxBytes);
    return (await _stt!.transcribe(pcm, language: code)).trim();
  }

  /// Las muestras de un WAV 16 kHz mono 16 bits, sin cabecera.
  static Uint8List pcmFromWav(Uint8List wav) {
    final view = ByteData.sublistView(wav);
    var offset = 12; // tras 'RIFF', tamaño y 'WAVE'
    while (offset + 8 <= wav.length) {
      final id = String.fromCharCodes(wav, offset, offset + 4);
      final size = view.getUint32(offset + 4, Endian.little);
      final start = offset + 8;
      if (id == 'data') {
        final end = start + size > wav.length ? wav.length : start + size;
        return Uint8List.sublistView(wav, start, end);
      }
      offset = start + size + (size & 1); // los chunks se rellenan a tamaño par
    }
    throw const FormatException('WAV sin datos');
  }

  // ───────────────────────────── Conversación ─────────────────────────────

  /// Empieza una conversación nueva (con cada foto nueva o tras una interrupción).
  Future<void> newConversation(String lang) async {
    await load();
    await _closeChat();
    _chat = await _model!.createChat(
      systemInstruction: systemInstructionFor(lang),
      supportImage: true,
      supportAudio: true,
      temperature: ModelConfig.temperature,
      topK: ModelConfig.topK, // por defecto es 1 (greedy): respuestas siempre iguales
      maxOutputTokens: ModelConfig.maxOutputTokens,
    );
  }

  /// Envía un turno y devuelve el texto en streaming. LFM2.5-VL admite una
  /// imagen por conversación: va en el primer turno.
  Stream<String> ask({
    required String text,
    Uint8List? imageJpeg,
    Uint8List? audioWav,
    required String lang,
  }) async* {
    if (_chat == null) await newConversation(lang);
    await _chat!.addQueryChunk(
      Message(
        text: text,
        isUser: true, // imprescindible: si no, la respuesta llega vacía
        imageBytes: imageJpeg,
        audioBytes: audioWav,
      ),
    );
    await for (final r in _chat!.generateChatResponseAsync()) {
      switch (r) {
        case TextResponse(:final token):
          yield token;
        case ThinkingResponse() || FunctionCallResponse() || ParallelFunctionCallResponse():
          break;
      }
    }
  }

  /// Interrumpe la generación en curso.
  Future<void> stop() async {
    try {
      await _chat?.stopGeneration();
    } catch (e) {
      debugPrint('stopGeneration: $e');
    }
  }

  Future<void> _closeChat() async {
    final chat = _chat;
    _chat = null;
    if (chat != null) {
      try {
        await chat.close();
      } catch (_) {}
    }
  }

  Future<void> endConversation() => _closeChat();

  Future<void> uninstall() async {
    await _closeChat();
    await _stt?.close();
    _stt = null;
    await _model?.close();
    _model = null;
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_modelIdKey);
    if (id != null) {
      try {
        await FlutterEdgeAi.uninstallModel(id);
      } catch (e) {
        debugPrint('uninstall: $e');
      }
    }
    try {
      await FlutterEdgeAi.uninstallStt();
    } catch (e) {
      debugPrint('uninstallStt: $e');
    }
    await prefs.remove(_modelIdKey);
    await prefs.remove(_sttKey);
    await prefs.remove(_tierKey);
  }
}

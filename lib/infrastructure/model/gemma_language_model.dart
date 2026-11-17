/// Implementación de [LanguageModel] con Gemma 4 E2B sobre `flutter_edge_ai`.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/model_config.dart';
import '../../domain/ports/language_model.dart';

/// Gemma 4 E2B ejecutándose en el móvil con el motor LiteRT-LM.
///
/// Es la única clase de la app que conoce `flutter_edge_ai`. Notas sobre la
/// librería que hay que respetar:
/// - Los mensajes del usuario deben llevar `isUser: true`; si no, la respuesta
///   llega vacía.
/// - El `topK` por defecto es 1 (decodificación voraz): se fija explícitamente.
/// - Tras `stopGeneration` el motor puede olvidar las imágenes del contexto.
class GemmaLanguageModel implements LanguageModel {
  /// Crea el modelo. [preferences] guarda el identificador del modelo instalado.
  GemmaLanguageModel({required SharedPreferences preferences}) : _preferences = preferences;

  static const String _installedModelIdKey = 'co_mundo.installed_model_id';

  final SharedPreferences _preferences;
  bool _engineInitialized = false;
  InferenceModel? _model;
  InferenceChat? _chat;
  CancelToken? _downloadCancelToken;

  @override
  String get description => _model == null
      ? '${ModelConfig.displayName} · sin cargar'
      : '${ModelConfig.displayName} · ${_model!.activeBackend?.name ?? 'cpu'}';

  @override
  bool get hasConversation => _chat != null;

  @override
  int? get usedContextTokens => _chat?.currentTokens;

  /// Registra el motor LiteRT-LM en la librería. Solo se hace una vez.
  Future<void> _ensureEngineInitialized() async {
    if (_engineInitialized) return;
    await FlutterEdgeAi.initialize(inferenceEngines: [const LiteRtLmEngine()]);
    _engineInitialized = true;
  }

  InferenceInstallationBuilder _installationBuilder() => FlutterEdgeAi.installModel(
        modelType: ModelType.general,
        fileType: ModelFileType.litertlm,
      ).fromNetwork(ModelConfig.downloadUrl, foreground: true);

  @override
  Future<bool> isInstalled() async {
    await _ensureEngineInitialized();
    final installedModelId = _preferences.getString(_installedModelIdKey);
    if (installedModelId == null) return false;
    return FlutterEdgeAi.isModelInstalled(installedModelId);
  }

  @override
  Future<void> download({required void Function(int percent) onProgress}) async {
    await _ensureEngineInitialized();
    // La notificación de progreso permite que la descarga siga en primer plano (Android 13+).
    try {
      await Permission.notification.request();
    } on Exception catch (error) {
      debugPrint('Permiso de notificaciones: $error');
    }

    final cancelToken = CancelToken();
    _downloadCancelToken = cancelToken;
    var lastReportedPercent = -1;
    try {
      final installation = await _installationBuilder()
          .withProgress((percent) {
            final clampedPercent = percent.clamp(0, 100).toInt();
            if (clampedPercent != lastReportedPercent) {
              lastReportedPercent = clampedPercent;
              onProgress(clampedPercent);
            }
          })
          .withCancelToken(cancelToken)
          .install();
      await _preferences.setString(_installedModelIdKey, installation.modelId);
      onProgress(100);
    } catch (error) {
      if (CancelToken.isCancel(error)) throw const ModelDownloadCancelledException();
      rethrow;
    } finally {
      _downloadCancelToken = null;
    }
  }

  @override
  void cancelDownload() => _downloadCancelToken?.cancel('Cancelado por el adulto');

  @override
  Future<void> load() async {
    if (_model != null) return;
    await _ensureEngineInitialized();
    // Vuelve a marcar el modelo como activo; no descarga nada si ya está en disco.
    try {
      await _installationBuilder().install();
    } on Exception catch (error) {
      debugPrint('Activación del modelo al cargar: $error');
    }
    _model = await FlutterEdgeAi.getActiveModel(
      maxTokens: ModelConfig.contextWindowTokens,
      supportImage: true,
      supportAudio: true,
      // En Android la GPU (OpenCL) es la opción más rápida; en iOS Metal falla
      // al crear el motor de esta familia de modelos, así que se usa la CPU.
      preferredBackend: Platform.isIOS ? PreferredBackend.cpu : PreferredBackend.gpu,
    );
    debugPrint('Modelo cargado: $description');
  }

  @override
  Future<void> startConversation(String systemInstruction) async {
    await load();
    await endConversation();
    _chat = await _model!.createChat(
      systemInstruction: systemInstruction,
      supportImage: true,
      supportAudio: true,
      temperature: ModelConfig.temperature,
      topK: ModelConfig.topK,
      maxOutputTokens: ModelConfig.maxOutputTokens,
    );
  }

  @override
  Future<void> endConversation() async {
    final chatToClose = _chat;
    _chat = null;
    if (chatToClose == null) return;
    try {
      await chatToClose.close();
    } on Exception catch (error) {
      debugPrint('Cierre de la conversación: $error');
    }
  }

  @override
  Stream<String> ask(ModelQuery query) async* {
    final chat = _chat;
    if (chat == null) throw StateError('No hay ninguna conversación abierta');
    await chat.addQueryChunk(
      Message(
        text: query.text,
        isUser: true,
        imageBytes: query.imageBytes,
        audioBytes: query.audioWavBytes,
      ),
    );
    await for (final response in chat.generateChatResponseAsync()) {
      switch (response) {
        case TextResponse(:final token):
          yield token;
        case ThinkingResponse() || FunctionCallResponse() || ParallelFunctionCallResponse():
          break;
      }
    }
  }

  @override
  Future<void> stopGeneration() async {
    try {
      await _chat?.stopGeneration();
    } on Exception catch (error) {
      debugPrint('Interrupción de la generación: $error');
    }
  }

  @override
  Future<void> uninstall() async {
    await endConversation();
    await _model?.close();
    _model = null;
    final installedModelId = _preferences.getString(_installedModelIdKey);
    if (installedModelId != null) {
      try {
        await FlutterEdgeAi.uninstallModel(installedModelId);
      } on Exception catch (error) {
        debugPrint('Desinstalación del modelo: $error');
      }
    }
    await _preferences.remove(_installedModelIdKey);
  }
}

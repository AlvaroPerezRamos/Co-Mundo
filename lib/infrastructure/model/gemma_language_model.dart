// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [LanguageModel] con Gemma 4 E2B sobre `flutter_edge_ai`.

/// Implementación de [LanguageModel] con Gemma 4 E2B sobre `flutter_edge_ai`.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/model_config.dart';
import '../../core/text/tool_call_text_filter.dart';
import '../../domain/models/diagram_topic.dart';
import '../../domain/models/engine_settings.dart';
import '../../domain/ports/language_model.dart';

/// Gemma 4 E2B ejecutándose en el móvil con el motor LiteRT-LM.
///
/// Es la única clase de la app que conoce `flutter_edge_ai`. Notas sobre la
/// librería que hay que respetar:
/// - Los mensajes del usuario deben llevar `isUser: true`; si no, la respuesta
///   llega vacía.
/// - El `topK` por defecto es 1 (decodificación voraz): se fija explícitamente.
/// - Tras `stopGeneration` el motor puede olvidar las imágenes del contexto.
/// - Si la GPU no se puede usar, la librería cae a la CPU sin avisar: el
///   backend real se lee de `activeBackend` después de cargar.
class GemmaLanguageModel implements LanguageModel {
  /// Crea el modelo.
  ///
  /// `preferences` guarda el identificador del modelo instalado y
  /// `engineSettings` indica dónde se ejecuta al cargarlo.
  GemmaLanguageModel({required this._preferences, this._engineSettings = const EngineSettings()});

  static const String _installedModelIdKey = 'co_mundo.installed_model_id';

  /// Nombre de la herramienta que enseña un diagrama.
  static const String _showDiagramToolName = 'show_diagram';

  /// Nombre de la herramienta que abre la cámara.
  static const String _takePhotoToolName = 'take_photo';

  /// Vueltas máximas del bucle de herramientas: una llamada y la respuesta en
  /// palabras. Evita que el modelo encadene diagramas sin llegar a hablar.
  static const int _maxToolTurns = 2;

  /// Herramienta para enseñar un diagrama de la biblioteca de la app.
  ///
  /// La descripción va en inglés porque es la que lee el modelo, igual en
  /// todos los idiomas.
  static final Tool _showDiagramTool = Tool(
    name: _showDiagramToolName,
    description:
        'Shows the child a simple picture of one of the listed topics. Call it every time the question is about '
        'one of these topics, even if the child does not ask for a picture, and also answer with words.',
    parameters: {
      'type': 'object',
      'properties': {
        'topic': {
          'type': 'string',
          'enum': [for (final topic in DiagramTopic.values) topic.toolId],
          'description': 'The picture to show.',
        },
      },
      'required': ['topic'],
    },
  );

  /// Herramienta para abrir la cámara cuando el niño pide hacer una foto.
  ///
  /// Hace falta porque en algunos móviles el reconocedor de voz no devuelve
  /// texto y la pregunta llega a Gemma como audio: sin texto, la app no puede
  /// reconocer la orden «¡saca la foto!», pero el modelo sí la entiende.
  static final Tool _takePhotoTool = Tool(
    name: _takePhotoToolName,
    description:
        'Opens the camera to take a new photo. Call it only when the child asks you to take a photo or a '
        'picture, for example "take the photo" or "saca la foto". Do not call it for any other question.',
    parameters: {'type': 'object', 'properties': <String, dynamic>{}},
  );

  final SharedPreferences _preferences;
  bool _engineInitialized = false;
  InferenceModel? _model;
  InferenceChat? _chat;
  CancelToken? _downloadCancelToken;
  EngineSettings _engineSettings;
  Future<void>? _loading;

  /// Se activa al interrumpir la respuesta; corta el bucle de herramientas.
  bool _generationStopped = false;
  int? _lastLoadMilliseconds;

  @override
  String get description {
    final model = _model;
    final requested = 'requested: text ${_engineSettings.textEngineLabel} · photo ${_engineSettings.visionUnit.label}';
    if (model == null) return '${ModelConfig.displayName} · not loaded · $requested';
    final activeTextBackend = model.activeBackend?.name.toUpperCase() ?? 'CPU';
    final loadMilliseconds = _lastLoadMilliseconds;
    final loadTime = loadMilliseconds == null ? '' : ' · loaded in ${(loadMilliseconds / 1000).toStringAsFixed(1)} s';
    // Se muestra el backend real del texto: si la GPU falló, aquí se ve «CPU».
    // Es un texto técnico del diagnóstico, por eso va en inglés en todos los idiomas.
    return '${ModelConfig.displayName} · $requested · text running on $activeTextBackend$loadTime';
  }

  @override
  EngineSettings get engineSettings => _engineSettings;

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

  /// Instalación del modelo. Se repite en cada carga para marcarlo como activo.
  ///
  /// El tipo debe ser `gemma4` y no `general`: la librería decide si envía las
  /// herramientas al motor nativo según el tipo del modelo *cargado*, no según
  /// el que se pasa al crear el chat. Con `general` las herramientas no
  /// llegaban al modelo y nunca las usaba. El identificador del modelo sale del
  /// nombre del archivo, así que cambiar el tipo no provoca otra descarga.
  InferenceInstallationBuilder _installationBuilder() => FlutterEdgeAi.installModel(
    modelType: ModelType.gemma4,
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
  Future<void> load() {
    if (_model != null) return Future.value();
    // Si ya se está cargando, se espera a esa misma carga en vez de lanzar otra.
    return _loading ??= _loadModel().whenComplete(() => _loading = null);
  }

  Future<void> _loadModel() async {
    final loadStopwatch = Stopwatch()..start();
    await _ensureEngineInitialized();
    // Vuelve a marcar el modelo como activo; no descarga nada si ya está en disco.
    try {
      await _installationBuilder().install();
    } on Exception catch (error) {
      debugPrint('Activación del modelo al cargar: $error');
    }
    final engineSettings = _engineSettings;
    _model = await FlutterEdgeAi.getActiveModel(
      maxTokens: ModelConfig.contextWindowTokens,
      supportImage: true,
      supportAudio: true,
      preferredBackend: _backendFor(engineSettings.textUnit),
      preferredVisionBackend: _backendFor(engineSettings.visionUnit),
      // Sin indicarlo, la GPU usa precisión media (fp16), que con Gemma 4 en
      // Adreno puede corromper el texto. En CPU la librería ignora el valor.
      activationDataType: engineSettings.fullPrecision ? ActivationDataType.float32 : null,
    );
    _lastLoadMilliseconds = loadStopwatch.elapsedMilliseconds;
    debugPrint('Modelo cargado: $description');
  }

  /// Traduce la unidad de cálculo al backend de la librería.
  ///
  /// En iOS, Metal falla al crear el motor de esta familia de modelos, así que
  /// allí se usa siempre la CPU.
  static PreferredBackend _backendFor(ComputeUnit computeUnit) {
    if (Platform.isIOS) return PreferredBackend.cpu;
    return switch (computeUnit) {
      ComputeUnit.cpu => PreferredBackend.cpu,
      ComputeUnit.gpu => PreferredBackend.gpu,
    };
  }

  @override
  Future<void> configureEngine(EngineSettings engineSettings) async {
    if (engineSettings == _engineSettings) return;
    _engineSettings = engineSettings;
    // Si había una carga en curso, se deja terminar antes de descargar el modelo.
    try {
      await _loading;
    } catch (error) {
      debugPrint('Carga anterior al cambiar de motor: $error');
    }
    await endConversation();
    final loadedModel = _model;
    _model = null;
    _lastLoadMilliseconds = null;
    try {
      await loadedModel?.close();
    } on Exception catch (error) {
      debugPrint('Cierre del modelo al cambiar de motor: $error');
    }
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
      // Gemma 4 lleva tokens propios de tool calling: con este tipo, LiteRT-LM
      // inserta las herramientas en el prompt y extrae las llamadas él mismo.
      // Debe coincidir con el tipo de la instalación (ver _installationBuilder).
      modelType: ModelType.gemma4,
      supportsFunctionCalls: true,
      tools: [_showDiagramTool, _takePhotoTool],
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
  Stream<String> ask(
    ModelQuery query, {
    void Function(DiagramTopic topic)? onDiagramRequested,
    void Function()? onPhotoRequested,
  }) async* {
    final chat = _chat;
    if (chat == null) throw StateError('No hay ninguna conversación abierta');
    _generationStopped = false;
    await chat.addQueryChunk(
      Message(text: query.text, isUser: true, imageBytes: query.imageBytes, audioBytes: query.audioWavBytes),
    );
    // Las llamadas que llegan como texto se quitan aquí:
    // - si el modelo escribe texto antes de llamar a la herramienta, la librería
    //   devuelve también el JSON de la llamada como texto;
    // - a veces el modelo escribe la llamada con la sintaxis propia de Gemma
    //   (`show_diagram{topic:<|"|>water_cycle<|"|>}`) y la librería no la ejecuta.
    //   En ese caso se hace igualmente lo que pedía: enseñar el diagrama o abrir la cámara.
    final toolCallFilter = ToolCallTextFilter(
      textualToolNames: const [_showDiagramToolName, _takePhotoToolName],
      onTextualToolCall: (call) {
        if (call.name == _takePhotoToolName) {
          debugPrint(
            '[co_mundo.tool_call] textual ${call.name} -> ${onPhotoRequested == null ? 'rejected' : 'opened'}',
          );
          onPhotoRequested?.call();
          return;
        }
        final topic = DiagramTopic.fromToolId(call.arguments['topic']);
        debugPrint(
          '[co_mundo.tool_call] textual ${call.name} ${call.arguments} -> ${topic == null ? 'rejected' : 'shown'}',
        );
        if (topic != null) onDiagramRequested?.call(topic);
      },
    );
    // Gemma 4 E2B, cuando usa la herramienta, devuelve solo la llamada y ningún
    // texto. Este bucle de la librería ejecuta la herramienta, le devuelve el
    // resultado al modelo y vuelve a generar para que siga hablando.
    final responses = chat.generateChatResponseWithTools(
      onToolCall: (call) {
        // El texto que genere después no debe quedar pegado al de antes de la llamada.
        toolCallFilter.markToolCallBoundary();
        return _answerToolCall(call, onDiagramRequested, onPhotoRequested);
      },
      maxToolTurns: _maxToolTurns,
      isCancelled: () => _generationStopped,
    );
    await for (final response in responses) {
      switch (response) {
        case TextResponse(:final token):
          final visibleText = toolCallFilter.add(token);
          if (visibleText.isNotEmpty) yield visibleText;
        // El bucle ya ha respondido a las llamadas; aquí solo llega texto o razonamiento.
        case FunctionCallResponse() || ParallelFunctionCallResponse() || ThinkingResponse():
          break;
      }
    }
    final remainingText = toolCallFilter.close();
    if (remainingText.isNotEmpty) yield remainingText;
  }

  /// Ejecuta una llamada a herramienta del modelo y devuelve lo que se le contesta.
  ///
  /// El tema se valida contra [DiagramTopic]: si el modelo se inventa uno, no
  /// se enseña nada y se le pide que responda solo con palabras.
  Map<String, dynamic> _answerToolCall(
    FunctionCallResponse call,
    void Function(DiagramTopic topic)? onDiagramRequested,
    void Function()? onPhotoRequested,
  ) {
    if (call.name == _takePhotoToolName) {
      debugPrint('[co_mundo.tool_call] ${call.name} -> ${onPhotoRequested == null ? 'rejected' : 'opened'}');
      if (onPhotoRequested == null) {
        return {'opened': false, 'note': 'The camera cannot be opened now. Answer the child with words only.'};
      }
      onPhotoRequested();
      // La app dice su propia frase al abrir la cámara: el modelo no debe añadir nada.
      return {'opened': true, 'note': 'The camera is opening now. Do not say anything else.'};
    }
    final topic = call.name == _showDiagramToolName ? DiagramTopic.fromToolId(call.args['topic']) : null;
    debugPrint('[co_mundo.tool_call] ${call.name} ${call.args} -> ${topic == null ? 'rejected' : 'shown'}');
    if (topic == null || onDiagramRequested == null) {
      return {'shown': false, 'note': 'No picture is available. Answer the child with words only.'};
    }
    onDiagramRequested(topic);
    return {
      'shown': true,
      'note': 'The child is looking at the picture now. Answer the question with words, briefly and simply.',
    };
  }

  @override
  Future<void> stopGeneration() async {
    // También corta el bucle de herramientas, para que no vuelva a generar tras la parada.
    _generationStopped = true;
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

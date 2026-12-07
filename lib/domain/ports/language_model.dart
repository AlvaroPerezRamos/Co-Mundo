// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato del modelo de lenguaje y visión que se ejecuta en el dispositivo.

/// Contrato del modelo de lenguaje y visión que se ejecuta en el dispositivo.
library;

import 'dart:typed_data';

import '../models/diagram_topic.dart';
import '../models/engine_settings.dart';

/// Se lanza cuando el adulto cancela la descarga del modelo.
final class ModelDownloadCancelledException implements Exception {
  /// Crea la excepción.
  const ModelDownloadCancelledException();

  @override
  String toString() => 'Descarga del modelo cancelada';
}

/// Consulta que se envía al modelo en un turno de conversación.
final class ModelQuery {
  /// Crea una consulta.
  const ModelQuery({required this.text, this.imageBytes, this.audioWavBytes});

  /// Texto del turno (la pregunta, o la instrucción que acompaña al audio).
  final String text;

  /// Imagen que se adjunta al turno, si hay que enviarla.
  final Uint8List? imageBytes;

  /// Audio WAV de 16 kHz mono con la pregunta, si llega por voz.
  final Uint8List? audioWavBytes;
}

/// Modelo multimodal que se ejecuta en el dispositivo.
///
/// La app solo depende de este contrato. La implementación concreta
/// (`GemmaLanguageModel`) es la única que conoce la librería de inferencia, de
/// modo que cambiar de librería o de modelo no afecta al resto del código.
abstract interface class LanguageModel {
  /// Descripción legible del modelo y del motor activo (para el diagnóstico).
  String get description;

  /// Indica si hay una conversación abierta en el motor.
  bool get hasConversation;

  /// Tokens ocupados en la conversación actual, si el motor lo informa.
  int? get usedContextTokens;

  /// Indica si el modelo ya está descargado e instalado.
  Future<bool> isInstalled();

  /// Descarga e instala el modelo, informando del progreso entre 0 y 100.
  ///
  /// Lanza [ModelDownloadCancelledException] si se llama a [cancelDownload].
  Future<void> download({required void Function(int percent) onProgress});

  /// Cancela la descarga en curso, si la hay.
  void cancelDownload();

  /// Configuración del motor con la que se carga el modelo.
  EngineSettings get engineSettings;

  /// Carga el modelo en memoria. No hace nada si ya está cargado.
  Future<void> load();

  /// Cambia dónde y cómo se ejecuta el modelo.
  ///
  /// Si la configuración es distinta de la actual, cierra la conversación y
  /// descarga el modelo de memoria; el siguiente [load] lo carga con la nueva.
  /// Quien llame debe volver a enviar la foto, porque la conversación se pierde.
  Future<void> configureEngine(EngineSettings engineSettings);

  /// Abre una conversación nueva con la [systemInstruction] indicada y cierra
  /// la anterior, si la había.
  Future<void> startConversation(String systemInstruction);

  /// Cierra la conversación actual.
  Future<void> endConversation();

  /// Envía un turno a la conversación abierta y devuelve la respuesta token a token.
  ///
  /// Si el modelo pide enseñar un diagrama con la herramienta `show_diagram` y
  /// el tema existe en [DiagramTopic], se llama a [onDiagramRequested]. Después
  /// el modelo sigue respondiendo con palabras, que llegan por el mismo flujo.
  ///
  /// Si el niño pide hacer una foto y el modelo llama a la herramienta
  /// `take_photo`, se llama a [onPhotoRequested]. Sin [onPhotoRequested] (por
  /// ejemplo, en las pruebas del diagnóstico) se le contesta al modelo que la
  /// cámara no se puede abrir.
  Stream<String> ask(
    ModelQuery query, {
    void Function(DiagramTopic topic)? onDiagramRequested,
    void Function()? onPhotoRequested,
  });

  /// Interrumpe la generación en curso.
  ///
  /// Tras interrumpir, el motor puede olvidar las imágenes de la conversación:
  /// quien llame debe volver a enviar la foto en el siguiente turno.
  Future<void> stopGeneration();

  /// Borra el modelo del dispositivo.
  Future<void> uninstall();
}

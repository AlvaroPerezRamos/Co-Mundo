// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Parámetros del modelo de lenguaje y visión que usa la app.

/// Parámetros del modelo de lenguaje y visión que usa la app.
///
/// Se centralizan aquí para que cambiar de modelo o ajustar el muestreo
/// suponga tocar un único archivo.
library;

/// Configuración de Gemma 4 E2B en formato LiteRT-LM.
abstract final class ModelConfig {
  /// Nombre legible del modelo (se muestra en la zona de padres y en el diagnóstico).
  static const String displayName = 'Gemma 4 E2B';

  /// URL pública del modelo (no necesita token de Hugging Face).
  static const String downloadUrl =
      'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/main/gemma-4-E2B-it.litertlm';

  /// Tamaño exacto del fichero en bytes (≈ 2,4 GB).
  static const int downloadSizeBytes = 2588147712;

  /// Ventana de contexto en tokens. Con imagen y audio hacen falta al menos 4096.
  static const int contextWindowTokens = 4096;

  /// Ocupación del contexto a partir de la cual se abre una conversación nueva.
  ///
  /// Al llenarse el contexto, la librería descarta el mensaje más antiguo, que
  /// es justo el que lleva la foto. Por eso la app se adelanta: abre una
  /// conversación nueva con la foto y un resumen antes de llegar al límite.
  static const int contextRebuildThresholdTokens = 2600;

  /// Máximo de tokens generados por respuesta (unas cuatro frases cortas con margen).
  static const int maxOutputTokens = 320;

  /// Temperatura de muestreo: baja para que las respuestas sean prudentes.
  static const double temperature = 0.3;

  /// Top-k de muestreo. Por defecto la librería usa 1 (respuestas siempre iguales).
  static const int topK = 50;

  /// Lado en píxeles de la foto cuadrada que recibe el modelo.
  ///
  /// El preprocesador de Gemma 4 E2B la amplía a 768 × 768 («Resize image
  /// from 512x512 to 768x768» en el log del motor). Se probó a enviarla ya a
  /// 768 con la prueba de 30 fotos (instrucción v12): mismo acierto (27/30) y
  /// el mismo tiempo de foto al modelo (34,3 s frente a 33,8 s de mediana). Se
  /// queda en 512 porque ocupa menos memoria y no se pierde nada medible.
  static const int imageSidePixels = 512;
}

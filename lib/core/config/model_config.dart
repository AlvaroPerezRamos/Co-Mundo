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
  /// Es el tamaño con el que trabaja el preprocesador de Gemma 4 E2B: el log
  /// del motor muestra «Resize image from 512x512 to 768x768» cuando se le
  /// enviaba a 512. Enviarla ya a 768 no añade trabajo al modelo (procesa 768
  /// en ambos casos) y conserva el detalle de objetos pequeños, que con 512 se
  /// perdía al ampliar.
  static const int imageSidePixels = 768;
}

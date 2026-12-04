// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Tiempos de la interacción con el niño.

/// Tiempos de la interacción con el niño.
///
/// Todos los plazos de la experiencia viven aquí para poder ajustarlos tras las
/// pruebas con usuarios sin buscar números repartidos por el código.
library;

/// Plazos y duraciones de la experiencia.
abstract final class InteractionTimings {
  /// Duración de cada número de la cuenta atrás de la foto.
  static const Duration countdownStep = Duration(milliseconds: 950);

  /// Tiempo que tarda el párpado en abrirse antes de empezar la cuenta atrás.
  static const Duration eyelidOpening = Duration(milliseconds: 700);

  /// Pausa tras la foto para que se vea el destello antes de cerrar la cámara.
  static const Duration afterShutter = Duration(milliseconds: 450);

  /// Pausa tras el sonido de «empiezo a escuchar» para que no se grabe.
  static const Duration listeningCueGap = Duration(milliseconds: 120);

  /// Duración mínima de una grabación para considerarla una pregunta.
  static const Duration minimumQuestionLength = Duration(milliseconds: 700);

  /// Tiempo durante el que se escucha la orden «saca la foto» tras cada respuesta.
  static const Duration photoCommandWindow = Duration(seconds: 45);

  /// Tiempo máximo de espera a que el motor libere una generación interrumpida.
  static const Duration interruptedGenerationGrace = Duration(seconds: 3);

  /// Tiempo máximo que una pregunta espera a que el modelo termine de procesar
  /// la foto. Pasado este plazo se cancela la preparación y la foto viaja con
  /// la pregunta, como si no se hubiera preparado.
  static const Duration photoPreparationLimit = Duration(seconds: 90);

  /// Tiempo en segundo plano tras el que se olvidan la foto y la conversación.
  static const Duration sessionTimeout = Duration(minutes: 2);
}

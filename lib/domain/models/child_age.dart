// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Edad del niño que usa la app y nivel de lenguaje que le corresponde.

/// Edad del niño que usa la app y nivel de lenguaje que le corresponde.
library;

/// Nivel de vocabulario con el que responde el personaje.
///
/// Un niño de 4 años y uno de 10 no entienden las mismas palabras: el primero
/// necesita frases muy cortas y comparaciones con lo que ve cada día; el
/// segundo puede aprender el nombre exacto de las cosas si se le explica.
enum VocabularyLevel {
  /// De 3 a 5 años: frases muy cortas y palabras del día a día.
  earlyYears,

  /// De 6 a 8 años: frases cortas y alguna palabra nueva, siempre explicada.
  primary,

  /// De 9 a 12 años: respuestas algo más largas y términos precisos explicados.
  older;

  /// Edad máxima (incluida) del nivel [earlyYears].
  static const int _earlyYearsMaximumAge = 5;

  /// Edad máxima (incluida) del nivel [primary].
  static const int _primaryMaximumAge = 8;

  /// Devuelve el nivel que corresponde a [age], en años cumplidos.
  static VocabularyLevel forAge(int age) {
    if (age <= _earlyYearsMaximumAge) return earlyYears;
    if (age <= _primaryMaximumAge) return primary;
    return older;
  }
}

/// Límites de la edad que el adulto puede indicar en la app.
abstract final class ChildAge {
  /// Edad mínima que se puede elegir.
  static const int minimum = 3;

  /// Edad máxima que se puede elegir.
  static const int maximum = 12;

  /// Edad que se supone mientras el adulto no indique otra.
  ///
  /// Está en el centro del público inicial de la app (4 a 8 años), que después
  /// se amplió a 3–12 con tres niveles de vocabulario.
  static const int assumed = 6;

  /// Todas las edades que se pueden elegir, de menor a mayor.
  static List<int> get selectable => [for (var age = minimum; age <= maximum; age++) age];

  /// Ajusta [age] al rango permitido; protege frente a valores guardados corruptos.
  static int clamp(int age) => age.clamp(minimum, maximum);
}

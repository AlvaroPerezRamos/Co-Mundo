// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Idiomas que ofrece la app.

/// Idiomas que ofrece la app.
library;

/// Idioma de la conversación: determina la voz, el reconocimiento, las frases
/// del personaje y la instrucción de sistema del modelo.
enum AppLanguage {
  /// Español de España.
  spanishSpain(localeTag: 'es-ES', displayName: 'Español (España)'),

  /// Español de Latinoamérica.
  spanishLatinAmerica(localeTag: 'es-MX', displayName: 'Español (Latinoamérica)'),

  /// Inglés.
  english(localeTag: 'en-US', displayName: 'English');

  const AppLanguage({required this.localeTag, required this.displayName});

  /// Etiqueta BCP-47 que esperan los motores de voz (por ejemplo, `es-ES`).
  final String localeTag;

  /// Nombre visible en la zona de padres.
  final String displayName;

  /// Indica si el idioma es una variante del español.
  bool get isSpanish => localeTag.startsWith('es');

  /// Identificador de configuración regional con guion bajo (`es_ES`), el
  /// formato que pide `speech_to_text`.
  String get underscoredLocale => localeTag.replaceAll('-', '_');

  /// Código de idioma de la interfaz (`es`, `en`), sin región.
  String get languageCode => localeTag.split('-').first;

  /// Idioma con el que arranca la app la primera vez. Es el inglés porque la
  /// guía docente de la asignatura exige la interfaz en inglés.
  static const AppLanguage defaultLanguage = english;

  /// Devuelve el idioma cuya etiqueta coincide con [localeTag], o
  /// [defaultLanguage] si no hay ninguno.
  static AppLanguage fromLocaleTag(String? localeTag) {
    for (final language in values) {
      if (language.localeTag == localeTag) return language;
    }
    return defaultLanguage;
  }
}

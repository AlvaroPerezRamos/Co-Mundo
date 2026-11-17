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

  /// Devuelve el idioma cuya etiqueta coincide con [localeTag], o el español de
  /// España si no hay ninguno.
  static AppLanguage fromLocaleTag(String? localeTag) {
    for (final language in values) {
      if (language.localeTag == localeTag) return language;
    }
    return spanishSpain;
  }
}

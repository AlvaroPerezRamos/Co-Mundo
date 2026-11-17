/// Limpieza de texto antes de mostrarlo o leerlo en voz alta.
library;

/// Quita del texto los elementos que la síntesis de voz leería en voz alta o
/// que no deben mostrarse en la burbuja.
abstract final class SpeechTextCleaner {
  /// Marcas de formato Markdown.
  static final RegExp _markdownSymbols = RegExp(r'[*_#`~>|\[\]]');

  /// Emojis y símbolos gráficos.
  static final RegExp _emojis = RegExp(r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]', unicode: true);

  /// Devuelve [text] sin Markdown, sin emojis y con los espacios normalizados.
  static String clean(String text) =>
      text.replaceAll(_markdownSymbols, '').replaceAll(_emojis, '').replaceAll(RegExp(r'\s+'), ' ').trim();
}

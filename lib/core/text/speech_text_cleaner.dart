// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Limpieza de texto antes de mostrarlo o leerlo en voz alta.

/// Limpieza de texto antes de mostrarlo o leerlo en voz alta.
library;

/// Quita del texto los elementos que la síntesis de voz leería en voz alta o
/// que no deben mostrarse en la burbuja.
abstract final class SpeechTextCleaner {
  /// Marcas de formato Markdown.
  static final RegExp _markdownSymbols = RegExp(r'[*_#`~>|\[\]]');

  /// Emojis y símbolos gráficos.
  static final RegExp _emojis = RegExp(r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]', unicode: true);

  /// Letras que no pertenecen al alfabeto latino (cirílico, griego, chino…).
  static final RegExp _nonLatinLetter = RegExp(r'(?!\p{Script=Latin})\p{L}', unicode: true);

  /// Devuelve [text] sin Markdown, sin emojis y con los espacios normalizados.
  static String clean(String text) =>
      text.replaceAll(_markdownSymbols, '').replaceAll(_emojis, '').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Indica si [text] contiene letras de un alfabeto que la app no usa.
  ///
  /// Todos los idiomas de la app se escriben con el alfabeto latino. Si el
  /// modelo mezcla otro alfabeto («unos altav отлисos»), el texto está
  /// corrupto (le pasa a Gemma 4 en algunas GPU) y no debe llegar al niño.
  static bool containsForeignScript(String text) => _nonLatinLetter.hasMatch(text);
}

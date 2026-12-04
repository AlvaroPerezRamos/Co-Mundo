// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Filtro que quita del texto del modelo las llamadas a herramientas en JSON.

/// Filtro que quita del texto del modelo las llamadas a herramientas en JSON.
library;

/// Quita del flujo de texto los bloques JSON de llamadas a herramientas.
///
/// Cuando Gemma 4 escribe texto *antes* de llamar a una herramienta («¡Claro!
/// Mira, te muestro un diagrama…»), la librería devuelve además el JSON crudo
/// de la llamada (`{"role":"assistant","tool_calls":[…]}`) como si fuera
/// texto. Sin este filtro llegaba a la burbuja y a la voz del personaje.
///
/// Trabaja fragmento a fragmento, como llegan los tokens: retiene una `{`
/// hasta saber si empieza una llamada y, si es así, descarta todo hasta la
/// `}` que la cierra, respetando las llaves dentro de cadenas.
final class ToolCallTextFilter {
  /// Comienzos de bloque que identifican una llamada a herramienta.
  static const List<String> _callMarkers = ['{"role"', '{"tool_calls"'];

  /// Texto retenido porque puede ser el comienzo de una llamada.
  final StringBuffer _heldText = StringBuffer();

  bool _insideCall = false;
  int _braceDepth = 0;
  bool _insideString = false;
  bool _escapeNext = false;

  /// Recibe un fragmento del modelo y devuelve el texto que ya se puede entregar.
  String add(String fragment) {
    final visibleText = StringBuffer();
    for (final character in fragment.split('')) {
      if (_insideCall) {
        _skipCallCharacter(character);
      } else if (_heldText.isEmpty) {
        if (character == '{') {
          _heldText.write(character);
        } else {
          visibleText.write(character);
        }
      } else {
        _holdOrRelease(character, visibleText);
      }
    }
    return visibleText.toString();
  }

  /// Devuelve el texto retenido al terminar la respuesta, si no era una llamada.
  ///
  /// Una llamada sin cerrar se descarta: es JSON cortado, no texto para el niño.
  String close() {
    final remainingText = _insideCall ? '' : _heldText.toString();
    _heldText.clear();
    _insideCall = false;
    return remainingText;
  }

  void _holdOrRelease(String character, StringBuffer visibleText) {
    _heldText.write(character);
    final heldText = _heldText.toString();
    if (_callMarkers.contains(heldText)) {
      // Empieza una llamada: se descarta hasta cerrar la llave inicial.
      _heldText.clear();
      _insideCall = true;
      _braceDepth = 1;
      _insideString = false;
      _escapeNext = false;
      return;
    }
    if (_callMarkers.any((marker) => marker.startsWith(heldText))) return;
    // No era una llamada: se entrega lo retenido. Si termina en otra `{`,
    // esa sí se retiene, porque puede empezar una llamada.
    _heldText.clear();
    if (character == '{') {
      visibleText.write(heldText.substring(0, heldText.length - 1));
      _heldText.write(character);
    } else {
      visibleText.write(heldText);
    }
  }

  void _skipCallCharacter(String character) {
    if (_escapeNext) {
      _escapeNext = false;
    } else if (_insideString) {
      if (character == r'\') _escapeNext = true;
      if (character == '"') _insideString = false;
    } else if (character == '"') {
      _insideString = true;
    } else if (character == '{') {
      _braceDepth++;
    } else if (character == '}') {
      _braceDepth--;
      if (_braceDepth == 0) _insideCall = false;
    }
  }
}

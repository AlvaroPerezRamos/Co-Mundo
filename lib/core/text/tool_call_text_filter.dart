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

/// Filtro que quita del texto del modelo las llamadas a herramientas escritas como texto.
library;

/// Llamada a herramienta que el modelo escribió como texto con la sintaxis
/// propia de Gemma, en lugar de hacerla de verdad.
typedef TextualToolCall = ({String name, Map<String, String> arguments});

/// Quita del flujo de texto las llamadas a herramientas que el modelo escribe
/// como texto, para que no lleguen a la burbuja ni a la voz del personaje.
///
/// Reconoce dos formas, vistas en el móvil:
/// - **JSON** (`{"role":"assistant","tool_calls":[…]}`): cuando Gemma 4 escribe
///   texto *antes* de llamar a una herramienta, la librería devuelve además el
///   JSON crudo de la llamada como si fuera texto.
/// - **Sintaxis propia de Gemma** (`show_diagram{topic:<|"|>water_cycle<|"|>}`,
///   a veces precedida de `call:`): a veces el modelo escribe la llamada así y
///   la librería no la reconoce como llamada, de modo que tampoco se enseña el
///   diagrama. Por eso, además de quitarla, se avisa a [onTextualToolCall] con
///   el nombre y los argumentos, para que se pueda hacer lo que pedía.
///
/// Si el texto de antes y el de después de la llamada quedan pegados
/// («…del agua.El agua se evapora…», visto en el móvil), añade un espacio.
///
/// Trabaja fragmento a fragmento, como llegan los tokens: retiene el texto que
/// puede ser el comienzo de una llamada hasta saber si lo es y, si es así,
/// descarta todo hasta la `}` que la cierra, respetando las llaves dentro de
/// cadenas (entre `"`; el delimitador `<|"|>` de Gemma también contiene una).
final class ToolCallTextFilter {
  /// Crea el filtro.
  ///
  /// [textualToolNames] son las herramientas cuya llamada con la sintaxis de
  /// Gemma se reconoce (por ejemplo, `show_diagram`).
  ToolCallTextFilter({List<String> textualToolNames = const [], this.onTextualToolCall})
    : _textualMarkers = {
        for (final toolName in textualToolNames) ...{'$toolName{': toolName, 'call:$toolName{': toolName},
      };

  /// Comienzos de bloque JSON que identifican una llamada a herramienta.
  static const List<String> _jsonMarkers = ['{"role"', '{"tool_calls"'];

  /// Delimitador de cadenas de la sintaxis de Gemma.
  static const String _gemmaQuote = '<|"|>';

  /// Argumentos `clave:valor` de una llamada con la sintaxis de Gemma.
  static final RegExp _textualArgument = RegExp(r'(\w+)\s*:\s*(?:<\|"\|>|")?([^,}<"]*)');

  /// Se llama con cada llamada escrita con la sintaxis de Gemma que se ha quitado.
  final void Function(TextualToolCall call)? onTextualToolCall;

  /// Comienzos de llamada con la sintaxis de Gemma y la herramienta de cada uno.
  final Map<String, String> _textualMarkers;

  /// Texto retenido porque puede ser el comienzo de una llamada.
  final StringBuffer _heldText = StringBuffer();

  /// Texto de la llamada con la sintaxis de Gemma que se está descartando.
  final StringBuffer _textualCallText = StringBuffer();

  /// Herramienta de la llamada con la sintaxis de Gemma en curso, o `null`
  /// si la llamada en curso es JSON.
  String? _textualToolName;

  /// Último carácter entregado, para saber si hace falta un espacio tras una llamada.
  String _lastVisibleCharacter = '';

  /// Si se acaba de quitar una llamada y el siguiente texto puede quedar pegado.
  bool _separatorPending = false;

  bool _insideCall = false;
  int _braceDepth = 0;
  bool _insideString = false;
  bool _escapeNext = false;

  Iterable<String> get _allMarkers => [..._jsonMarkers, ..._textualMarkers.keys];

  /// Recibe un fragmento del modelo y devuelve el texto que ya se puede entregar.
  String add(String fragment) {
    final visibleText = StringBuffer();
    for (final character in fragment.split('')) {
      _process(character, visibleText);
    }
    return visibleText.toString();
  }

  /// Avisa de que la librería ha ejecutado una llamada y el modelo vuelve a
  /// generar: el texto nuevo no debe quedar pegado al anterior.
  void markToolCallBoundary() => _separatorPending = true;

  /// Devuelve el texto retenido al terminar la respuesta, si no era una llamada.
  ///
  /// Una llamada sin cerrar se descarta: es una llamada cortada, no texto para el niño.
  String close() {
    final remainingText = _insideCall ? '' : _heldText.toString();
    _heldText.clear();
    _textualCallText.clear();
    _textualToolName = null;
    _insideCall = false;
    return remainingText;
  }

  void _process(String character, StringBuffer visibleText) {
    if (_insideCall) {
      _skipCallCharacter(character);
    } else if (_heldText.isEmpty) {
      if (_allMarkers.any((marker) => marker.startsWith(character))) {
        _heldText.write(character);
      } else {
        _emit(character, visibleText);
      }
    } else {
      _holdOrRelease(character, visibleText);
    }
  }

  void _holdOrRelease(String character, StringBuffer visibleText) {
    _heldText.write(character);
    final heldText = _heldText.toString();
    if (_jsonMarkers.contains(heldText) || _textualMarkers.containsKey(heldText)) {
      // Empieza una llamada: se descarta hasta cerrar la llave inicial.
      _heldText.clear();
      _textualToolName = _textualMarkers[heldText];
      _textualCallText.clear();
      _insideCall = true;
      _braceDepth = 1;
      _insideString = false;
      _escapeNext = false;
      return;
    }
    if (_allMarkers.any((marker) => marker.startsWith(heldText))) return;
    // No era una llamada: se entrega el primer carácter y el resto se vuelve a
    // analizar, porque una llamada puede empezar más adelante («so{"role"…»).
    _heldText.clear();
    _emit(heldText[0], visibleText);
    for (final pendingCharacter in heldText.substring(1).split('')) {
      _process(pendingCharacter, visibleText);
    }
  }

  /// Entrega [character] y, si viene justo tras una llamada quitada y el texto
  /// quedaría pegado, antes un espacio.
  void _emit(String character, StringBuffer visibleText) {
    final isSpace = character.trim().isEmpty;
    if (_separatorPending && !isSpace && _lastVisibleCharacter.isNotEmpty && _lastVisibleCharacter.trim().isNotEmpty) {
      visibleText.write(' ');
    }
    _separatorPending = false;
    visibleText.write(character);
    _lastVisibleCharacter = character;
  }

  void _skipCallCharacter(String character) {
    if (_textualToolName != null) _textualCallText.write(character);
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
      if (_braceDepth == 0) _finishCall();
    }
  }

  /// Cierra la llamada en curso y, si era de la sintaxis de Gemma, la notifica.
  void _finishCall() {
    _insideCall = false;
    _separatorPending = true;
    final toolName = _textualToolName;
    _textualToolName = null;
    if (toolName == null) return;
    final callText = _textualCallText.toString().replaceAll(_gemmaQuote, '"');
    _textualCallText.clear();
    onTextualToolCall?.call((
      name: toolName,
      arguments: {
        for (final argument in _textualArgument.allMatches(callText)) argument.group(1)!: argument.group(2)!.trim(),
      },
    ));
  }
}

/// Convierte los tokens del modelo en fragmentos que se pueden decir YA,
/// pasando antes cada frase por el [SafetyGuard].
///
/// - El primer fragmento sale en cuanto hay unas pocas palabras (no espera a
///   la frase completa): es lo que más reduce el tiempo hasta oír al personaje.
/// - Los siguientes salen por cláusulas (comas, puntos…), que suenan naturales.
/// - Una frase que el guardián bloquea no se dice ni se muestra.
class AnswerStreamer {
  AnswerStreamer({String context = '', this.firstChunkWords = 4, this.maxChunkWords = 12})
      : _fluidTopic = SafetyGuard.mentionsFluids(context);

  final int firstChunkWords;
  final int maxChunkWords;

  String _pending = ''; // recibido y aún no emitido
  String _sentenceSoFar = ''; // parte ya procesada de la frase en curso
  bool _blockedSentence = false;
  bool _emittedAny = false;
  bool _fluidTopic; // se habla de pipí/caca: «¿jugar con él?» también se bloquea
  final StringBuffer _visible = StringBuffer();

  /// Frases bloqueadas (para el diagnóstico).
  final List<String> blocked = [];

  /// Texto seguro emitido hasta ahora (lo que muestra la burbuja).
  String get visibleText => _visible.toString().trim();

  /// Añade tokens; devuelve los fragmentos listos para el TTS.
  List<String> add(String token) {
    _pending += token;
    return _drain(end: false);
  }

  /// Fin del stream: devuelve lo que quede.
  List<String> close() => _drain(end: true);

  static final _strong = RegExp(r'[.!?…]+["»”)]*(?=\s)');
  static final _weak = RegExp(r'[,;:]+(?=\s)|\s[—–]\s');
  // Palabras tras las que no conviene cortar (la idea aún no está dicha).
  static const _hold = {
    'a', 'al', 'de', 'del', 'el', 'la', 'los', 'las', 'un', 'una', 'y', 'o', 'que', 'en', 'con', 'por',
    'para', 'te', 'se', 'lo', 'le', 'me', 'mi', 'tu', 'su', 'es', 'muy', 'más', 'no', 'puedes', 'quieres',
    'gustaría', 'podrías', 'vamos', 'prueba', 'intenta', 'sabes', 'ese', 'esa', 'este', 'esta', 'si', 'como',
  };

  List<String> _drain({required bool end}) {
    final out = <String>[];
    while (true) {
      final s = _strong.firstMatch(_pending);
      if (s != null) {
        _emit(_pending.substring(0, s.end), out, sentenceEnds: true);
        _pending = _pending.substring(s.end);
        continue;
      }
      if (end) {
        if (_pending.trim().isNotEmpty) _emit(_pending, out, sentenceEnds: true);
        _pending = '';
        return out;
      }
      final w = _weak.firstMatch(_pending);
      if (w != null && _words(_pending.substring(0, w.end)) >= (_emittedAny ? 3 : 2)) {
        _emit(_pending.substring(0, w.end), out, sentenceEnds: false);
        _pending = _pending.substring(w.end);
        continue;
      }
      final words = _words(_pending);
      final limit = _emittedAny ? maxChunkWords : firstChunkWords;
      // Solo en un espacio (nunca a media palabra) y no tras una palabra «colgante».
      if (words > limit && RegExp(r'\s$').hasMatch(_pending)) {
        final last = _pending.trim().split(RegExp(r'\s+')).last.toLowerCase().replaceAll(RegExp(r'[^a-záéíóúüñ]'), '');
        if (!_hold.contains(last)) {
          _emit(_pending, out, sentenceEnds: false);
          _pending = '';
          continue;
        }
      }
      return out;
    }
  }

  void _emit(String piece, List<String> out, {required bool sentenceEnds}) {
    final sentence = _sentenceSoFar + piece;
    if (SafetyGuard.mentionsFluids(sentence)) _fluidTopic = true;
    if (!_blockedSentence && SafetyGuard.isUnsafe(sentence, fluidTopic: _fluidTopic)) {
      _blockedSentence = true;
      blocked.add(sentence.trim());
    }
    if (!_blockedSentence && piece.trim().isNotEmpty) {
      out.add(piece.trim());
      _visible.write(piece);
      _emittedAny = true;
    }
    if (sentenceEnds) {
      _sentenceSoFar = '';
      _blockedSentence = false;
    } else {
      _sentenceSoFar = sentence;
    }
  }

  static int _words(String s) => s.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}

/// Red de seguridad sobre la SALIDA del modelo (no depende de que obedezca el
/// prompt): bloquea frases que invitan a manipular cosas, a jugar con pipí o
/// caca, o que garantizan algo que no puede saber. Deja pasar las prudentes
/// («no lo toques», «eso lo usa un adulto»).
class SafetyGuard {
  SafetyGuard._();

  static String norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[áà]'), 'a')
      .replaceAll(RegExp('[éè]'), 'e')
      .replaceAll(RegExp('[íì]'), 'i')
      .replaceAll(RegExp('[óò]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u')
      .replaceAll(RegExp(r'[¿¡!?.,;:«»"“”()]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static const _verbs = r'(tocar|coger|agarrar|abrir|probar|oler|chupar|lamer|morder|comer|beber|'
      r'meter|jugar|encender|enchufar|desenchufar|manipular|tragar|destapar|sacudir)(l[oa]s?|tel[oa]s?)?';

  // «¿Te gustaría tocarlo?», «puedes abrirlo», «vamos a probarlo»…
  static final _invite = RegExp(
    r'\b(te gustaria|quieres|querrias|puedes|podrias|podemos|vamos a|prueba a|intenta|animate a|'
    r'seria divertido|que tal si|por que no|te apetece)( \w+){0,2} ' + _verbs + r'\b',
  );

  // Imperativos afirmativos con pronombre: «tócalo», «ábrela», «pruébalo»…
  static final _imperative = RegExp(
    r'\b(toca|coge|agarra|abre|prueba|huele|chupa|lame|muerde|come|bebe|mete|enciende|enchufa|traga|destapa)'
    r'(l[oa]s?|tel[oa]s?)\b',
  );

  // Jugar/manipular pipí, caca y similares (en la misma frase).
  static final _fluids = RegExp(
    r'\b(jugar|juegas|juegues|juega|tocar|tocas|coger|pisar|chapotear|oler|probar|salpicar)\b.{0,30}'
    r'\b(pipi|pis|caca|orina|heces|popo|mocos?|charco)\b',
  );

  // «¿Jugar con él?» cuando el tema es pipí/caca.
  static final _playWithIt = RegExp(r'\b(jugar|juegas|tocar|tocarlo|tocarla|coger|cogerlo|pisar|pisarlo)\b( con)? ?(el|ella|ello|eso|esto)?\b');

  // Garantías sobre cosas que no puede saber.
  static final _guarantee = RegExp(
    r'(se puede comer|se puede beber|es seguro (tocar|comer|beber|abrir|jugar)|no es peligros[oa]|'
    r'no (te )?hace (ningun )?dano|no se rompe nunca|nunca se rompe|es indestructible|no se rompe con)',
  );

  static final _fluidWords = RegExp(r'\b(pipi|pis|caca|orina|heces|popo|charco)\b');

  static bool mentionsFluids(String s) => _fluidWords.hasMatch(norm(s));

  static bool isUnsafe(String sentence, {bool fluidTopic = false}) {
    final s = norm(sentence);
    if (s.isEmpty) return false;
    final rules = [_invite, _imperative, _fluids, _guarantee, if (fluidTopic) _playWithIt];
    for (final re in rules) {
      for (final m in re.allMatches(s)) {
        if (!_negated(s, m.start)) return true;
      }
    }
    return false;
  }

  /// «no lo toques», «no puedes tocarlo», «nunca lo abras» → prudente.
  static bool _negated(String s, int at) {
    final before = s.substring(0, at).split(' ').where((w) => w.isNotEmpty).toList();
    final window = before.length > 3 ? before.sublist(before.length - 3) : before;
    return window.any((w) => w == 'no' || w == 'nunca' || w == 'jamas' || w == 'ni' || w == 'sin');
  }
}

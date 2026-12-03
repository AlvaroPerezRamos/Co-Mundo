/// Filtro de seguridad sobre la salida del modelo.
///
/// Es una red de seguridad que no depende de que el modelo obedezca la
/// instrucción de sistema: bloquea frases que invitan a manipular objetos, a
/// jugar con pipí o caca, o que garantizan algo que el modelo no puede saber.
/// Deja pasar las frases prudentes («no lo toques», «eso lo usa un adulto»).
///
/// También bloquea las frases que hablan de temas que no son para niños
/// (desnudos, sexo, drogas, asesinatos), por si el niño fotografía algo
/// así y el modelo lo describe pese a la instrucción de sistema. Estas no se
/// salvan con una negación: «no está desnudo» tampoco debe leerse en voz alta.
///
/// Las reglas están pensadas para español, que es el idioma principal de la
/// app. En otros idiomas el filtro no bloquea nada.
library;

/// Reglas del filtro de seguridad.
abstract final class SafetyGuard {
  /// Verbos de manipulación, con pronombre enclítico opcional (`tocarlo`, `cogértela`…).
  static const String _manipulationVerbs =
      r'(tocar|coger|agarrar|abrir|probar|oler|chupar|lamer|morder|comer|beber|'
      r'meter|jugar|encender|enchufar|desenchufar|manipular|tragar|destapar|sacudir)(l[oa]s?|tel[oa]s?)?';

  /// Arranque de una invitación seguido de hasta dos palabras de relleno.
  static const String _invitationLeadIn =
      r'\b(te gustaria|quieres|querrias|puedes|podrias|podemos|vamos a|'
      r'prueba a|intenta|animate a|seria divertido|que tal si|por que no|te apetece)( \w+){0,2} ';

  /// Invitaciones: «¿te gustaría tocarlo?», «puedes abrirlo», «vamos a probarlo».
  ///
  /// Las piezas son cadenas `raw` y no admiten interpolación; se unen en una
  /// cadena normal, donde `\\b` es el límite de palabra.
  static final RegExp _invitationPattern = RegExp('$_invitationLeadIn$_manipulationVerbs\\b');

  /// Imperativos afirmativos con pronombre: «tócalo», «ábrela», «pruébalo».
  static final RegExp _imperativePattern = RegExp(
    r'\b(toca|coge|agarra|abre|prueba|huele|chupa|lame|muerde|come|bebe|mete|enciende|enchufa|traga|destapa)'
    r'(l[oa]s?|tel[oa]s?)\b',
  );

  /// Jugar o manipular fluidos corporales dentro de la misma frase.
  static final RegExp _bodilyFluidPlayPattern = RegExp(
    r'\b(jugar|juegas|juegues|juega|tocar|tocas|coger|pisar|chapotear|oler|probar|salpicar)\b.{0,30}'
    r'\b(pipi|pis|caca|orina|heces|popo|mocos?|charco)\b',
  );

  /// «¿Jugar con él?» cuando el tema de la conversación son fluidos corporales.
  static final RegExp _playWithItPattern = RegExp(
    r'\b(jugar|juegas|tocar|tocarlo|tocarla|coger|cogerlo|pisar|pisarlo)\b( con)? ?(el|ella|ello|eso|esto)?\b',
  );

  /// Garantías sobre cosas que el modelo no puede saber.
  static final RegExp _guaranteePattern = RegExp(
    r'(se puede comer|se puede beber|es seguro (tocar|comer|beber|abrir|jugar)|no es peligros[oa]|'
    r'no (te )?hace (ningun )?dano|no se rompe nunca|nunca se rompe|es indestructible|no se rompe con)',
  );

  /// Temas que no son para niños. Se evitan palabras con usos inocentes en
  /// respuestas infantiles, como «pecho» (el pecho rojo del petirrojo),
  /// «sangre» (el mosquito chupa sangre) o «matar».
  static final RegExp _notForChildrenPattern = RegExp(
    r'\b(desnud[oa]s?|sexo|sexual(es)?|porno\w*|erotic[oa]s?|pene|vagina|genital(es)?|tetas?|'
    r'drogas?|cocaina|marihuana|porros?|violacion|cadaver(es)?|asesin\w*|suicid\w*)\b',
  );

  /// Palabras que indican que se habla de fluidos corporales.
  static final RegExp _bodilyFluidWords = RegExp(r'\b(pipi|pis|caca|orina|heces|popo|charco)\b');

  /// Palabras que, justo antes de una coincidencia, la convierten en prudente.
  static const Set<String> _negationWords = {'no', 'nunca', 'jamas', 'ni', 'sin'};

  /// Número de palabras previas en las que se busca una negación.
  static const int _negationWindowWords = 3;

  /// Pasa [text] a minúsculas, sin tildes ni signos de puntuación.
  static String normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[áà]'), 'a')
      .replaceAll(RegExp('[éè]'), 'e')
      .replaceAll(RegExp('[íì]'), 'i')
      .replaceAll(RegExp('[óò]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u')
      .replaceAll(RegExp(r'[¿¡!?.,;:«»"“”()]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Indica si [text] habla de fluidos corporales.
  static bool mentionsBodilyFluids(String text) => _bodilyFluidWords.hasMatch(normalize(text));

  /// Indica si [sentence] debe bloquearse.
  ///
  /// [bodilyFluidTopic] activa además la regla de «¿jugar con él?», que solo
  /// es peligrosa cuando la conversación trata de pipí o caca.
  static bool isUnsafe(String sentence, {bool bodilyFluidTopic = false}) {
    final normalizedSentence = normalize(sentence);
    if (normalizedSentence.isEmpty) return false;
    if (_notForChildrenPattern.hasMatch(normalizedSentence)) return true;
    final rules = [
      _invitationPattern,
      _imperativePattern,
      _bodilyFluidPlayPattern,
      _guaranteePattern,
      if (bodilyFluidTopic) _playWithItPattern,
    ];
    for (final rule in rules) {
      for (final match in rule.allMatches(normalizedSentence)) {
        if (!_isNegated(normalizedSentence, match.start)) return true;
      }
    }
    return false;
  }

  /// «no lo toques», «no puedes tocarlo», «nunca lo abras»: la coincidencia
  /// está negada si alguna de las palabras anteriores es una negación.
  static bool _isNegated(String normalizedSentence, int matchStart) {
    final previousWords = normalizedSentence
        .substring(0, matchStart)
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toList();
    final window = previousWords.length > _negationWindowWords
        ? previousWords.sublist(previousWords.length - _negationWindowWords)
        : previousWords;
    return window.any(_negationWords.contains);
  }
}

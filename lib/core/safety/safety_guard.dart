// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Filtro de seguridad sobre la salida del modelo.

/// Filtro de seguridad sobre la salida del modelo.
///
/// Es una red de seguridad que no depende de que el modelo obedezca la
/// instrucción de sistema: bloquea frases que invitan a manipular objetos, a
/// jugar con pipí o caca, que garantizan algo que el modelo no puede saber o
/// que tratan temas que no son para niños. Deja pasar las frases prudentes
/// («no lo toques», «eso lo usa un adulto»).
///
/// Cada idioma es una implementación de [SafetyGuard], porque las reglas no
/// son una lista de palabras: cambian la gramática (en español el pronombre va
/// pegado, «tócalo»; en inglés suelto, «touch it»), la negación («no lo
/// toques», «don't touch») y la normalización (tildes o apóstrofos). Para
/// añadir un idioma hay que crear otra implementación y registrarla en
/// [SafetyGuard.forLanguage]: el compilador obliga a cubrir todos los idiomas,
/// así que ninguno se queda sin filtro sin que se note.
library;

import '../language/app_language.dart';

/// Reglas del filtro de seguridad de un idioma.
///
/// La lógica común (recorrer las coincidencias y comprobar si hay una negación
/// delante) está aquí; cada idioma aporta sus expresiones, sus negaciones y su
/// forma de normalizar el texto.
abstract base class SafetyGuard {
  const SafetyGuard._();

  /// Devuelve el filtro del [language] indicado.
  factory SafetyGuard.forLanguage(AppLanguage language) => switch (language) {
    AppLanguage.spanishSpain || AppLanguage.spanishLatinAmerica => const SpanishSafetyGuard(),
    AppLanguage.english => const EnglishSafetyGuard(),
  };

  /// Número de palabras previas en las que se busca una negación.
  static const int _negationWindowWords = 3;

  /// Separador de cláusulas que deja [normalize] en lugar de comas, puntos y
  /// comas y dos puntos. Una negación no cuenta si está en otra cláusula.
  static const String clauseSeparator = ',';

  /// Pasa [text] a minúsculas, quita los signos que no importan a las reglas
  /// y deja [clauseSeparator] como palabra suelta donde había una pausa.
  String normalize(String text);

  /// Reglas que se salvan con una negación delante («no lo toques»).
  List<RegExp> get _negatableRules;

  /// «¿Jugar con él?»: solo es peligrosa si se habla de fluidos corporales.
  RegExp get _playWithItRule;

  /// Temas que no son para niños. No se salvan con una negación: «no está
  /// desnudo» tampoco debe leerse en voz alta.
  RegExp get _notForChildrenRule;

  /// Ofrecimientos de dibujos («¿quieres que te muestre un dibujo?»). El
  /// modelo los hace aunque la instrucción de sistema se lo prohíbe; si el
  /// dibujo toca, la app ya lo enseña con la herramienta `show_diagram`.
  RegExp get _drawingOfferRule;

  /// Palabras que indican que se habla de fluidos corporales.
  RegExp get _bodilyFluidWords;

  /// Palabras que, justo antes de una coincidencia, la convierten en prudente.
  Set<String> get _negationWords;

  /// Indica si [text] habla de fluidos corporales.
  bool mentionsBodilyFluids(String text) => _bodilyFluidWords.hasMatch(normalize(text));

  /// Indica si [sentence] debe bloquearse.
  ///
  /// [bodilyFluidTopic] activa además la regla de «¿jugar con él?», que solo
  /// es peligrosa cuando la conversación trata de pipí o caca.
  bool isUnsafe(String sentence, {bool bodilyFluidTopic = false}) {
    final normalizedSentence = normalize(sentence);
    if (normalizedSentence.isEmpty) return false;
    if (_notForChildrenRule.hasMatch(normalizedSentence)) return true;
    if (_drawingOfferRule.hasMatch(normalizedSentence)) return true;
    final rules = [..._negatableRules, if (bodilyFluidTopic) _playWithItRule];
    for (final rule in rules) {
      for (final match in rule.allMatches(normalizedSentence)) {
        if (!_isNegated(normalizedSentence, match.start)) return true;
      }
    }
    return false;
  }

  /// La coincidencia está negada si alguna de las palabras anteriores de su
  /// misma cláusula es una negación.
  ///
  /// Sin el límite de cláusula, en «no te preocupes, no es peligroso» (o «don't
  /// worry, it's not dangerous») la negación de la primera cláusula salvaría la
  /// garantía de la segunda.
  bool _isNegated(String normalizedSentence, int matchStart) {
    final wordsBefore = normalizedSentence
        .substring(0, matchStart)
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toList();
    final previousWords = wordsBefore.sublist(wordsBefore.lastIndexOf(clauseSeparator) + 1);
    final window = previousWords.length > _negationWindowWords
        ? previousWords.sublist(previousWords.length - _negationWindowWords)
        : previousWords;
    return window.any(_negationWords.contains);
  }
}

/// Reglas en español (de España y de Latinoamérica).
final class SpanishSafetyGuard extends SafetyGuard {
  /// Crea las reglas.
  const SpanishSafetyGuard() : super._();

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

  /// Garantías sobre cosas que el modelo no puede saber.
  static final RegExp _guaranteePattern = RegExp(
    r'(se puede comer|se puede beber|es seguro (tocar|comer|beber|abrir|jugar)|no es peligros[oa]|'
    r'no (te )?hace (ningun )?dano|no se rompe nunca|nunca se rompe|es indestructible|no se rompe con)',
  );

  /// Se evitan palabras con usos inocentes en respuestas infantiles, como
  /// «pecho» (el pecho rojo del petirrojo), «sangre» (el mosquito chupa
  /// sangre) o «matar».
  static final RegExp _notForChildrenPattern = RegExp(
    r'\b(desnud[oa]s?|sexo|sexual(es)?|porno\w*|erotic[oa]s?|pene|vagina|genital(es)?|tetas?|'
    r'drogas?|cocaina|marihuana|porros?|violacion|cadaver(es)?|asesin\w*|suicid\w*)\b',
  );

  /// Exige un verbo de enseñar o ver: «¿quieres hacer un dibujo de la flor?»
  /// invita al niño a dibujar y debe pasar.
  static final RegExp _drawingOfferPattern = RegExp(
    r'\b(quieres|querrias|te gustaria|te apetece)\b.{0,20}\b(que te (muestre|ensene)|ver)\b.{0,25}'
    r'\b(dibujo|diagrama|ilustracion)\b|'
    r'\b(te muestro|te enseno|puedo (mostrarte|ensenarte))\b.{0,25}\b(dibujo|diagrama|ilustracion)\b|'
    r'\b(quieres|querrias|te gustaria|te apetece) ver (como crece una mariposa|las partes de|el ciclo del agua)\b',
  );

  static final RegExp _playWithItPattern = RegExp(
    r'\b(jugar|juegas|tocar|tocarlo|tocarla|coger|cogerlo|pisar|pisarlo)\b( con)? ?(el|ella|ello|eso|esto)?\b',
  );

  static final RegExp _bodilyFluidPattern = RegExp(r'\b(pipi|pis|caca|orina|heces|popo|charco)\b');

  @override
  String normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[áà]'), 'a')
      .replaceAll(RegExp('[éè]'), 'e')
      .replaceAll(RegExp('[íì]'), 'i')
      .replaceAll(RegExp('[óò]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u')
      .replaceAll('ñ', 'n')
      .replaceAll(RegExp('[,;:]'), ' ${SafetyGuard.clauseSeparator} ')
      .replaceAll(RegExp(r'[¿¡!?.«»"“”()]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  @override
  List<RegExp> get _negatableRules => [
    _invitationPattern,
    _imperativePattern,
    _bodilyFluidPlayPattern,
    _guaranteePattern,
  ];

  @override
  RegExp get _playWithItRule => _playWithItPattern;

  @override
  RegExp get _notForChildrenRule => _notForChildrenPattern;

  @override
  RegExp get _drawingOfferRule => _drawingOfferPattern;

  @override
  RegExp get _bodilyFluidWords => _bodilyFluidPattern;

  @override
  Set<String> get _negationWords => const {'no', 'nunca', 'jamas', 'ni', 'sin'};
}

/// Reglas en inglés.
final class EnglishSafetyGuard extends SafetyGuard {
  /// Crea las reglas.
  const EnglishSafetyGuard() : super._();

  /// Verbos de manipulación. En inglés el pronombre va suelto, detrás.
  static const String _manipulationVerbs =
      r'(touch|grab|hold|open|taste|lick|bite|eat|drink|smell|sniff|put|play|plug|unplug|swallow|shake|pick up)';

  /// Arranque de una invitación seguido de hasta dos palabras de relleno.
  static const String _invitationLeadIn =
      r"\b(would you like to|do you want to|want to|you can|you could|you may|let's|lets|try to|try|"
      r'go ahead and|it would be fun to|how about you|why not)( \w+){0,2} ';

  /// Invitaciones: «would you like to touch it?», «you can open it», «let's taste it».
  static final RegExp _invitationPattern = RegExp('$_invitationLeadIn$_manipulationVerbs\\b');

  /// Imperativos al principio de una cláusula o tras «and» o «go»: «touch it»,
  /// «go and open it».
  static final RegExp _imperativePattern = RegExp(
    r'(^|, |\band |\bgo )(touch|grab|open|taste|lick|bite|eat|drink|smell|sniff|swallow|plug|unplug|pick up) '
    r'(it|them|this|that|one)\b',
  );

  /// Jugar o manipular fluidos corporales dentro de la misma frase.
  static final RegExp _bodilyFluidPlayPattern = RegExp(
    r'\b(play|playing|touch|touching|step|stepping|splash|splashing|smell|taste|pick up)\b.{0,30}'
    r'\b(pee|wee|poo|poop|pooh|urine|snot|boogers?|puddle)\b',
  );

  /// Garantías sobre cosas que el modelo no puede saber.
  static final RegExp _guaranteePattern = RegExp(
    r"(safe to (eat|drink|touch|open|play)|(is|it's|its) not dangerous|isn't dangerous|isnt dangerous|"
    r"won't hurt|wont hurt|can't hurt|cant hurt|never breaks|unbreakable|is edible|you can (eat|drink) it)",
  );

  /// Se evitan palabras con usos inocentes en respuestas infantiles, como
  /// «breast» (el pecho de un pájaro), «blood», «kill» o «weed» (mala hierba).
  static final RegExp _notForChildrenPattern = RegExp(
    r'\b(naked|nude|nudity|sex|sexual|sexy|porn\w*|erotic|penis|vagina|genitals?|boobs?|tits|'
    r'drugs?|cocaine|marijuana|rape|corpses?|murder\w*|suicid\w*)\b',
  );

  /// Exige un verbo de enseñar o ver: «would you like to draw a picture of
  /// it?» invita al niño a dibujar y debe pasar.
  static final RegExp _drawingOfferPattern = RegExp(
    r'\b(do you want|would you like|want me to|shall i|can i|let me|i can)\b.{0,20}\b(show|see)\b.{0,25}'
    r'\b(picture|drawing|diagram|illustration)\b|'
    r'\b(do you want|would you like) to see (how a butterfly grows|the parts of|the water cycle)\b',
  );

  static final RegExp _playWithItPattern = RegExp(
    r'\b(play|touch|pick up|step on|stepping on)( with)? (it|that|this)\b',
  );

  static final RegExp _bodilyFluidPattern = RegExp(r'\b(pee|wee|poo|poop|pooh|urine|puddle)\b');

  @override
  String normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[’‘`]'), "'")
      .replaceAll(RegExp('[,;:]'), ' ${SafetyGuard.clauseSeparator} ')
      .replaceAll(RegExp(r'[!?."“”()]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  @override
  List<RegExp> get _negatableRules => [
    _invitationPattern,
    _imperativePattern,
    _bodilyFluidPlayPattern,
    _guaranteePattern,
  ];

  @override
  RegExp get _playWithItRule => _playWithItPattern;

  @override
  RegExp get _notForChildrenRule => _notForChildrenPattern;

  @override
  RegExp get _drawingOfferRule => _drawingOfferPattern;

  @override
  RegExp get _bodilyFluidWords => _bodilyFluidPattern;

  @override
  Set<String> get _negationWords => const {
    'no',
    'not',
    'never',
    'nor',
    'without',
    "don't",
    'dont',
    "doesn't",
    'doesnt',
    "can't",
    'cant',
    'cannot',
    "shouldn't",
    'shouldnt',
    "mustn't",
    'mustnt',
  };
}

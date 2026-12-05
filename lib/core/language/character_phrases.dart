// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Frases propias del personaje (no generadas por el modelo).

/// Frases propias del personaje (no generadas por el modelo).
///
/// Cada idioma es una implementación de [CharacterPhrases]. Para añadir un
/// idioma nuevo basta con crear otra implementación y registrarla en
/// [CharacterPhrases.forLanguage]: no hay que modificar las existentes.
library;

import 'app_language.dart';

/// Contrato de las frases que dice el personaje en cada situación.
abstract interface class CharacterPhrases {
  /// Devuelve las frases del [language] indicado.
  factory CharacterPhrases.forLanguage(AppLanguage language) => switch (language) {
    AppLanguage.spanishSpain || AppLanguage.spanishLatinAmerica => const SpanishCharacterPhrases(),
    AppLanguage.english => const EnglishCharacterPhrases(),
  };

  /// Saludo al despertar.
  String get greeting;

  /// Mientras se carga el modelo.
  String get waking;

  /// Tras hacer la foto.
  String get photoTaken;

  /// Tras hacer una foto en la que se han pixelado caras: recuerda pedir permiso.
  String get photoTakenWithFacesHidden;

  /// Frase que se dice tras hacer la foto, según cuántas caras se han pixelado.
  ///
  /// Si se ha tapado alguna cara, el personaje lo dice y recuerda pedir
  /// permiso: refuerza el tutorial justo en el momento en que hace falta.
  String afterPhoto({required int hiddenFaces});

  /// No se ha entendido la pregunta.
  String get notHeard;

  /// La pulsación de la oreja ha sido demasiado corta.
  String get holdLonger;

  /// El niño ha arrastrado el dedo fuera de la oreja para descartar la pregunta.
  String get questionDiscarded;

  /// El niño ha interrumpido al personaje.
  String get interrupted;

  /// El modelo ha fallado o no ha devuelto nada.
  String get confused;

  /// El permiso de cámara está denegado.
  String get cameraBlocked;

  /// El permiso de micrófono está denegado.
  String get microphoneBlocked;

  /// La cámara ha fallado al abrirse o al hacer la foto.
  String get cameraFailed;

  /// Respuesta prudente cuando el filtro de seguridad bloquea toda la respuesta.
  String get unsafeAnswerFallback;

  /// El modelo ha enseñado un diagrama sin decir nada más.
  String get lookAtDiagram;

  /// Reacciones breves que se dicen al instante mientras el modelo piensa.
  List<String> get thinkingReactions;

  /// Número de la cuenta atrás de la foto ([number] entre 1 y 3).
  String countdownNumber(int number);

  /// Texto que acompaña a una pregunta enviada como audio.
  String get audioQuestionInstruction;

  /// Texto que acompaña a la foto cuando se envía al modelo nada más hacerla,
  /// antes de que el niño pregunte. Pide una respuesta mínima, porque solo
  /// interesa que el modelo procese la imagen.
  String get photoPreparationInstruction;

  /// Prefijo con el resumen de la conversación anterior, que se envía cuando
  /// se abre una conversación nueva por falta de contexto.
  ///
  /// [aboutPhoto] indica si hay una foto: sin ella no se habla de «la misma foto».
  String conversationSummary(List<({String question, String answer})> previousTurns, {required bool aboutPhoto});

  /// Indica si [heardText] es la orden de voz para hacer una foto.
  bool isPhotoCommand(String heardText);
}

/// Frases en español.
final class SpanishCharacterPhrases implements CharacterPhrases {
  /// Crea las frases en español.
  const SpanishCharacterPhrases();

  @override
  String get greeting => '¡Hola! ¿Qué me quieres enseñar hoy?';

  @override
  String get waking => 'Estoy despertándome… un momentito.';

  @override
  String get photoTaken => '¡Qué bonito! Ahora mantén pulsada mi orejita y pregúntame.';

  @override
  String get photoTakenWithFacesHidden => '¡Uy! He tapado la cara de una persona. Pide permiso antes de hacerle fotos.';

  @override
  String afterPhoto({required int hiddenFaces}) => hiddenFaces > 0 ? photoTakenWithFacesHidden : photoTaken;

  @override
  String get notHeard => 'Uy, no te he oído bien. ¿Me lo repites?';

  @override
  String get holdLonger => 'Mantén pulsada la orejita mientras me hablas.';

  @override
  String get questionDiscarded => '¡Vale! Lo olvido. Pregúntame otra cosa.';

  @override
  String get interrupted => '¡Vale, me callo! Te escucho.';

  @override
  String get confused => 'Uy, me he liado un poquito. ¿Probamos otra vez?';

  @override
  String get cameraBlocked => 'Mi ojito no puede abrirse. Pide a un adulto que me deje usar la cámara.';

  @override
  String get microphoneBlocked => 'Mi orejita no oye nada. Pide a un adulto que me deje usar el micrófono.';

  @override
  String get cameraFailed => 'Uy, se me ha cerrado el ojito. ¿Lo intentamos otra vez?';

  @override
  String get unsafeAnswerFallback => 'No estoy seguro de qué es. ¿Me lo enseñas más de cerca?';

  @override
  String get lookAtDiagram => '¡Mira este dibujo! Te ayuda a entenderlo.';

  @override
  List<String> get thinkingReactions => const ['¡Mmm!', '¡A ver!', '¡Uy, qué interesante!'];

  @override
  String countdownNumber(int number) => const ['Uno', 'Dos', 'Tres'][number - 1];

  @override
  String get audioQuestionInstruction => 'El audio es la pregunta del niño. Contesta a lo que dice.';

  @override
  String get photoPreparationInstruction =>
      '(Mensaje automático de la app, no del niño.) Esta es la foto que el niño acaba de hacer; todavía no '
      'ha preguntado nada. Mírala con atención. Responde a este mensaje solo con «Vale». Cuando el niño '
      'pregunte, respóndele con normalidad, según tus instrucciones.';

  @override
  String conversationSummary(List<({String question, String answer})> previousTurns, {required bool aboutPhoto}) {
    final summaryLines = [
      for (final turn in previousTurns) 'El niño dijo: «${turn.question}». Tú respondiste: «${turn.answer}».',
    ];
    final opening = aboutPhoto ? 'Seguimos hablando de la misma foto.' : 'Seguimos con la conversación.';
    return '$opening Esto es lo que hemos hablado:\n'
        '${summaryLines.join('\n')}\n'
        'Ahora el niño dice: ';
  }

  @override
  bool isPhotoCommand(String heardText) {
    final normalizedText = heardText.toLowerCase();
    final mentionsPhoto = normalizedText.contains('foto');
    final asksForIt =
        normalizedText.contains('saca') || normalizedText.contains('haz') || normalizedText.contains('hace');
    return mentionsPhoto && asksForIt;
  }
}

/// Frases en inglés.
final class EnglishCharacterPhrases implements CharacterPhrases {
  /// Crea las frases en inglés.
  const EnglishCharacterPhrases();

  @override
  String get greeting => 'Hi! What do you want to show me today?';

  @override
  String get waking => "I'm waking up… just a moment.";

  @override
  String get photoTaken => 'How lovely! Now hold my little ear and ask me.';

  @override
  String get photoTakenWithFacesHidden => "Oops! I covered someone's face. Ask before taking their photo.";

  @override
  String afterPhoto({required int hiddenFaces}) => hiddenFaces > 0 ? photoTakenWithFacesHidden : photoTaken;

  @override
  String get notHeard => "Oops, I didn't hear you well. Can you say it again?";

  @override
  String get holdLonger => 'Keep holding my little ear while you talk.';

  @override
  String get questionDiscarded => 'Okay! Forget it. Ask me something else.';

  @override
  String get interrupted => "Okay, I'll stop! I'm listening.";

  @override
  String get confused => 'Oops, I got a bit muddled. Shall we try again?';

  @override
  String get cameraBlocked => "My eye can't open. Ask a grown-up to let me use the camera.";

  @override
  String get microphoneBlocked => "My ear can't hear. Ask a grown-up to let me use the microphone.";

  @override
  String get cameraFailed => 'Oops, my eye closed. Shall we try again?';

  @override
  String get unsafeAnswerFallback => "I'm not sure what it is. Can you show me closer?";

  @override
  String get lookAtDiagram => 'Look at this picture! It helps you understand.';

  @override
  List<String> get thinkingReactions => const ['Hmm!', "Let's see!", 'Ooh, interesting!'];

  @override
  String countdownNumber(int number) => const ['One', 'Two', 'Three'][number - 1];

  @override
  String get audioQuestionInstruction => "The audio is the child's question. Answer what they say.";

  @override
  String get photoPreparationInstruction =>
      '(Automatic message from the app, not from the child.) This is the photo the child has just taken; they '
      "haven't asked anything yet. Look at it carefully. Reply to this message only with \"OK\". When the "
      'child asks, answer them normally, following your instructions.';

  @override
  String conversationSummary(List<({String question, String answer})> previousTurns, {required bool aboutPhoto}) {
    final summaryLines = [
      for (final turn in previousTurns) 'The child said: "${turn.question}". You answered: "${turn.answer}".',
    ];
    final opening = aboutPhoto ? "We're still talking about the same photo." : "We're carrying on our conversation.";
    return '$opening This is what we said:\n'
        '${summaryLines.join('\n')}\n'
        'Now the child says: ';
  }

  @override
  bool isPhotoCommand(String heardText) {
    final normalizedText = heardText.toLowerCase();
    return normalizedText.contains('photo') || normalizedText.contains('picture');
  }
}

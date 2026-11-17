/// Constantes de la app: modelo, instrucción de sistema y frases del personaje.
library;

class ModelConfig {
  ModelConfig._();

  /// Gemma 4 E2B (instrucciones) en formato LiteRT-LM. Público, sin token.
  static const url =
      'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/main/gemma-4-E2B-it.litertlm';

  /// Tamaño real del fichero (2 588 147 712 bytes ≈ 2,4 GB).
  static const sizeBytes = 2588147712;

  /// Ventana de contexto: con imagen + audio hacen falta ≥ 4096 tokens.
  static const contextTokens = 4096;

  /// Tope de tokens generados por respuesta (≈ 4 frases cortas con margen).
  static const maxOutputTokens = 320;

  /// Muestreo: temperatura baja (pocas sorpresas) y top-k amplio.
  static const temperature = 0.3;
  static const topK = 50;
}

/// Modelo de visión según la RAM del móvil. El pequeño es el elegido para
/// la experiencia infantil; el grande se reserva a móviles con mucha memoria.
enum VisionTier {
  small(
    'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/main/gemma-4-E2B-it.litertlm',
    2588147712,
  ),
  large(
    'https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm/resolve/main/gemma-4-E4B-it.litertlm',
    3659530240,
  );

  const VisionTier(this.url, this.sizeBytes);

  final String url;
  final int sizeBytes;
}

/// Oído de respaldo: Whisper base en formato LiteRT (30 s de ventana).
class SttConfig {
  SttConfig._();

  static const modelUrl =
      'https://huggingface.co/litert-community/whisper-base/resolve/main/whisper_base_30s_i8.tflite';
  static const tokenizerUrl =
      'https://huggingface.co/openai/whisper-base/resolve/main/tokenizer.json';

  /// Modelo + tokenizador.
  static const sizeBytes = 77012960 + 2480466;

  /// Whisper trabaja con ventanas de 30 segundos.
  static const maxSeconds = 30;
}

/// Instrucción de sistema exacta pedida para el modelo (en español).
const kSystemInstructionEs =
    'Eres un amigo curioso que explica el mundo a un niño pequeño. Responde '
    'en español, con frases cortas (máximo 4), palabras sencillas y tono '
    'cálido. Describe lo que ves en la foto y responde a la pregunta. '
    'Termina a veces con una pregunta que despierte curiosidad. Si la foto '
    'muestra algo peligroso (enchufes, fuego, medicinas, cuchillos), explica '
    'con calma que eso no se toca y que avise a un adulto. No pidas datos '
    'personales. Si no sabes algo, dilo con sencillez. Si en la foto hay '
    'personas, no especules sobre quiénes son.';

/// Idiomas que ofrece la zona de padres (código TTS/STT → nombre visible).
const kLanguages = <String, String>{
  'es-ES': 'Español (España)',
  'es-MX': 'Español (Latinoamérica)',
  'en-US': 'English',
};

String systemInstructionFor(String lang) {
  if (lang.startsWith('es')) return kSystemInstructionEs;
  // Misma instrucción, cambiando solo el idioma de respuesta.
  return kSystemInstructionEs.replaceFirst(
    'Responde en español',
    'Responde siempre en inglés (English)',
  );
}

/// Frases del personaje. Nada técnico: todo amable y corto.
class Phrases {
  const Phrases._(this._es);
  final bool _es;

  factory Phrases.of(String lang) => Phrases._(lang.startsWith('es'));

  String get hello => _es ? '¡Hola! ¿Qué me quieres enseñar hoy?' : 'Hi! What do you want to show me today?';
  String get photoTaken => _es ? '¡Qué bonito! Ahora mantén pulsada mi orejita y pregúntame.' : 'How lovely! Now hold my little ear and ask me.';
  String get notHeard => _es ? 'Uy, no te he oído bien, ¿me lo repites?' : "Oops, I didn't hear you well. Can you say it again?";
  String get holdLonger => _es ? 'Mantén pulsada la orejita mientras me hablas.' : 'Keep holding my little ear while you talk.';
  String get cancelled => _es ? '¡Vale! Lo olvido. Pregúntame otra cosa.' : 'Okay! Forget it. Ask me something else.';
  String get interrupted => _es ? '¡Vale, me callo! Te escucho.' : "Okay, I'll stop! I'm listening.";
  String get confused => _es ? 'Uy, me he liado un poquito. ¿Probamos otra vez?' : 'Oops, I got a bit muddled. Shall we try again?';
  String get cameraBlocked => _es
      ? 'Mi ojito no puede abrirse. Pide a un adulto que me deje usar la cámara.'
      : "My eye can't open. Ask a grown-up to let me use the camera.";
  String get micBlocked => _es
      ? 'Mi orejita no oye nada. Pide a un adulto que me deje usar el micrófono.'
      : "My ear can't hear. Ask a grown-up to let me use the microphone.";
  String get cameraFailed => _es ? 'Uy, se me ha cerrado el ojito. ¿Lo intentamos otra vez?' : 'Oops, my eye closed. Shall we try again?';
  String get sleepy => _es ? 'Estoy despertándome... un momentito.' : "I'm waking up... just a moment.";
  String get noPhotoYet => _es ? '' : '';
  String count(int n) => _es ? const ['', 'Uno', 'Dos', 'Tres'][n] : const ['', 'One', 'Two', 'Three'][n];

  /// Texto que acompaña al audio para el modelo.
  String audioPrompt({required bool withPhoto}) => _es
      ? (withPhoto
          ? 'Mira la foto y escucha el audio: es la pregunta del niño. Responde a lo que pregunta.'
          : 'Escucha el audio: es la pregunta del niño. Responde a lo que pregunta.')
      : (withPhoto
          ? 'Look at the photo and listen to the audio: it is the child asking. Answer the question.'
          : 'Listen to the audio: it is the child asking. Answer the question.');

  /// Texto cuando se usa la transcripción (fallback).
  String textPrompt(String question, {required bool withPhoto}) => _es
      ? (withPhoto ? 'Mira la foto. El niño pregunta: "$question"' : 'El niño pregunta: "$question"')
      : (withPhoto ? 'Look at the photo. The child asks: "$question"' : 'The child asks: "$question"');

  /// Frases de voz que disparan la cámara ("saca la foto").
  bool isPhotoCommand(String heard) {
    final t = heard.toLowerCase();
    if (_es) {
      return t.contains('foto') && (t.contains('saca') || t.contains('haz') || t.contains('hace'));
    }
    return t.contains('photo') || t.contains('picture');
  }
}

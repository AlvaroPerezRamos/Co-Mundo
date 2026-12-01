/// Traza de un turno para la pantalla de diagnóstico.
library;

/// Tipo de turno registrado en el diagnóstico.
enum TurnKind {
  /// El niño ha hecho una foto.
  photo('foto'),

  /// El modelo ha procesado la foto en segundo plano, antes de la pregunta.
  photoPreparation('foto al modelo'),

  /// El niño ha preguntado por voz.
  voice('voz'),

  /// El adulto ha escrito una pregunta en el diagnóstico.
  typed('texto');

  const TurnKind(this.label);

  /// Nombre visible.
  final String label;
}

/// Lo que recibe y produce cada pieza en un turno, con sus tiempos.
///
/// Solo vive en memoria: se pierde al cerrar la app y nunca se guarda.
class TurnTrace {
  /// Empieza a medir un turno del tipo [kind], escuchado por [hearingMethod].
  TurnTrace({required this.kind, required this.hearingMethod});

  /// Tipo de turno.
  final TurnKind kind;

  /// Cómo se obtuvo la pregunta: reconocedor local, audio al modelo o texto.
  final String hearingMethod;

  /// Configuración del motor del modelo durante el turno, para comparar
  /// tiempos entre CPU y GPU.
  String engine = '';

  /// En los turnos de foto: cuántas caras se pixelaron, o el fallo del detector.
  String facesHidden = '';

  /// Momento en que empezó el turno (el niño suelta la oreja o pulsa el ojo).
  final DateTime startedAt = DateTime.now();

  final Stopwatch _stopwatch = Stopwatch()..start();

  /// Milisegundos hasta la primera reacción sonora («¡Mmm!»).
  int? reactionMilliseconds;

  /// Milisegundos hasta tener el texto de la pregunta.
  int? transcriptMilliseconds;

  /// Lo que entendió el reconocedor.
  String transcript = '';

  /// Texto exacto enviado al modelo.
  String prompt = '';

  /// Si el turno llevaba la foto.
  bool imageSent = false;

  /// Si se abrió una conversación nueva en este turno.
  bool startedNewConversation = false;

  /// Tokens ocupados antes del turno.
  int? contextTokensBefore;

  /// Milisegundos que la pregunta esperó a que el modelo terminara de procesar
  /// la foto. Están incluidos en el tiempo hasta el primer token.
  int? photoWaitMilliseconds;

  /// Milisegundos hasta el primer token del modelo.
  int? firstTokenMilliseconds;

  /// Milisegundos hasta que sonó la primera palabra de la respuesta.
  int? firstAnswerSoundMilliseconds;

  /// Milisegundos hasta terminar el turno.
  int? totalMilliseconds;

  /// Respuesta completa del modelo, sin filtrar.
  String rawAnswer = '';

  /// Lo que finalmente se dijo al niño.
  String spokenAnswer = '';

  /// Frases bloqueadas por el filtro de seguridad.
  List<String> blockedSentences = const [];

  /// Resultado del turno: en curso, correcto, interrumpido, no oído o error.
  String outcome = 'en curso';

  /// Milisegundos transcurridos desde el inicio del turno.
  int get elapsedMilliseconds => _stopwatch.elapsedMilliseconds;

  /// Formatea [milliseconds] en segundos con dos decimales, o un guion si no hay dato.
  static String formatSeconds(int? milliseconds) =>
      milliseconds == null ? '–' : '${(milliseconds / 1000).toStringAsFixed(2)} s';
}

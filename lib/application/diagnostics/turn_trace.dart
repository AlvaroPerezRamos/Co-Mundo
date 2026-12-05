// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Traza de un turno para la pantalla de diagnóstico.

/// Traza de un turno para la pantalla de diagnóstico.
///
/// Solo guarda datos (enums, números y textos del modelo); los nombres que ve
/// el adulto los pone la interfaz en su idioma.
library;

import '../../domain/models/diagram_topic.dart';
import '../../domain/models/engine_settings.dart';
import '../listening/hearing_strategy.dart';
import 'turn_log.dart';

/// Tipo de turno registrado en el diagnóstico.
enum TurnKind {
  /// El niño ha hecho una foto.
  photo,

  /// El modelo ha procesado la foto en segundo plano, antes de la pregunta.
  photoPreparation,

  /// El niño ha preguntado por voz.
  voice,

  /// El adulto ha escrito una pregunta en el diagnóstico.
  typed,
}

/// Cómo terminó un turno.
enum TurnOutcome {
  /// Todavía no ha terminado.
  inProgress,

  /// Terminó bien.
  correct,

  /// El niño lo interrumpió o empezó otra acción.
  interrupted,

  /// El modelo falló o no devolvió nada.
  modelError,

  /// La cámara falló.
  cameraError,

  /// La pulsación de la oreja fue demasiado corta.
  pressTooShort,

  /// No se entendió la pregunta.
  notHeard,

  /// La pregunta era la orden «saca la foto».
  photoCommand,

  /// Se canceló (por ejemplo, la preparación de una foto sustituida por otra).
  cancelled,
}

/// Lo que recibe y produce cada pieza en un turno, con sus tiempos.
///
/// Solo vive en memoria: se pierde al cerrar la app y nunca se guarda.
class TurnTrace {
  /// Empieza a medir un turno del tipo [kind], escuchado por [hearingMethod]
  /// (nulo en los turnos sin pregunta, como las fotos).
  TurnTrace({required this.kind, this.hearingMethod});

  /// Tipo de turno.
  final TurnKind kind;

  /// Cómo se obtuvo la pregunta.
  final HearingMethod? hearingMethod;

  /// Configuración del motor del modelo durante el turno, para comparar
  /// tiempos entre CPU y GPU.
  EngineSettings? engine;

  /// Idioma de la conversación durante el turno (por ejemplo, `es-ES`).
  String? languageTag;

  /// Edad con la que se adaptaron las respuestas durante el turno.
  int? childAge;

  /// En los turnos de foto: cuántas caras se pixelaron.
  int? facesHidden;

  /// En los turnos de foto: si falló el detector de caras.
  bool faceDetectionFailed = false;

  /// Diagrama que el modelo pidió enseñar con la herramienta, si pidió alguno.
  DiagramTopic? diagram;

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

  /// Resultado del turno.
  TurnOutcome outcome = TurnOutcome.inProgress;

  /// Milisegundos transcurridos desde el inicio del turno.
  int get elapsedMilliseconds => _stopwatch.elapsedMilliseconds;

  /// Longitud máxima de la instrucción enviada al modelo en [toLogLines]; el
  /// resto se corta para que el log no crezca sin necesidad.
  static const int maximumLoggedPromptLength = 1500;

  /// El turno como líneas de log ([TurnLog]), con todos los datos que muestra
  /// el diagnóstico más el idioma y la edad.
  ///
  /// Sirve para recoger las pruebas en el móvil a partir del log de
  /// `flutter run`, sin copiar a mano la pantalla de diagnóstico; después,
  /// `tool/turn_log_report.dart` las convierte en una tabla. Los tiempos van
  /// en milisegundos y los enums con su nombre en el código.
  List<String> toLogLines() {
    final loggedPrompt = prompt.length > maximumLoggedPromptLength
        ? '${prompt.substring(0, maximumLoggedPromptLength)}…'
        : prompt;
    final turnData = <String, Object?>{
      'startedAt': startedAt.toIso8601String(),
      'kind': kind.name,
      'language': languageTag,
      'childAge': childAge,
      'hearingMethod': hearingMethod?.name,
      'engine': engine?.textEngineLabel,
      'visionUnit': engine?.visionUnit.label,
      'outcome': outcome.name,
      'reactionMs': reactionMilliseconds,
      'transcriptMs': transcriptMilliseconds,
      'photoWaitMs': photoWaitMilliseconds,
      'firstTokenMs': firstTokenMilliseconds,
      'firstWordMs': firstAnswerSoundMilliseconds,
      'totalMs': totalMilliseconds,
      'imageSent': imageSent,
      'newConversation': startedNewConversation,
      'contextTokensBefore': contextTokensBefore,
      'facesHidden': facesHidden,
      'faceDetectionFailed': faceDetectionFailed,
      'diagram': diagram?.name,
      'transcript': transcript,
      'prompt': loggedPrompt,
      'rawAnswer': rawAnswer,
      'spokenAnswer': spokenAnswer,
      'blockedSentences': blockedSentences,
    };
    return TurnLog.encode(turnData, turnId: '${startedAt.microsecondsSinceEpoch}');
  }

  /// Formatea [milliseconds] en segundos con dos decimales, o un guion si no hay dato.
  static String formatSeconds(int? milliseconds) =>
      milliseconds == null ? '–' : '${(milliseconds / 1000).toStringAsFixed(2)} s';
}

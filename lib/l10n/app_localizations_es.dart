// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Co-Mundo';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Borrar';

  @override
  String get yes => 'sí';

  @override
  String get no => 'no';

  @override
  String get notAvailable => '–';

  @override
  String get setupTitle => 'Antes de empezar';

  @override
  String setupModelDownload(String modelName) {
    return 'Co-Mundo necesita descargar una sola vez su modelo de inteligencia artificial, $modelName. Ocupa unos 2,4 GB.';
  }

  @override
  String get setupWifiTip => 'Conviene usar Wi-Fi y tener el móvil enchufado. Asegúrate de tener al menos 3 GB libres.';

  @override
  String get setupOfflineTip =>
      'Después, todo funciona sin internet y dentro del móvil: las fotos y la voz del niño nunca salen del dispositivo y se olvidan al cerrar la sesión.';

  @override
  String get setupParentsTip =>
      'Zona de padres: mantén pulsado el sol de la esquina superior derecha 3 segundos e introduce tu PIN.';

  @override
  String setupProgress(int percent, String downloaded, String total) {
    return '$percent %  ·  $downloaded de $total GB';
  }

  @override
  String get setupBackgroundTip => 'Puedes dejar la app en segundo plano: la descarga continúa.';

  @override
  String get setupDownload => 'Descargar (2,4 GB)';

  @override
  String get setupRetry => 'Reintentar';

  @override
  String get setupDownloadFailed =>
      'No se pudo completar la descarga. Se reintentará sola al volver el Wi-Fi y continuará donde se quedó. Comprueba que hay unos 3 GB libres.';

  @override
  String get parentsTitle => 'Zona de padres';

  @override
  String get parentsSectionVoice => 'Voz';

  @override
  String get parentsSpeechRate => 'Velocidad de la voz';

  @override
  String get parentsSpeechRateSlow => 'Despacio';

  @override
  String get parentsSpeechRateNormal => 'Normal';

  @override
  String get parentsSpeechRateFast => 'Rápido';

  @override
  String get parentsLanguage => 'Idioma';

  @override
  String get parentsVoiceTitle => 'Voz del personaje';

  @override
  String get parentsVoiceAutomatic => 'Automática (la mejor instalada)';

  @override
  String parentsVoiceName(String position) {
    String _temp0 = intl.Intl.selectLogic(position, {
      'voice0': 'Nube',
      'voice1': 'Sol',
      'voice2': 'Brisa',
      'voice3': 'Coral',
      'voice4': 'Cometa',
      'voice5': 'Arcoíris',
      'voice6': 'Trébol',
      'voice7': 'Ola',
      'voice8': 'Pino',
      'voice9': 'Lluvia',
      'other': 'Voz',
    });
    return '$_temp0';
  }

  @override
  String parentsVoiceNumbered(int number) {
    return 'Voz $number';
  }

  @override
  String get parentsVoiceHighQuality => 'alta calidad';

  @override
  String get parentsVoiceListen => 'Escuchar la voz';

  @override
  String get parentsVoiceNone => 'No hay voces sin conexión para este idioma: se usa la del sistema.';

  @override
  String get parentsVoiceInstallHint =>
      'Solo se ofrecen voces que funcionan sin internet. Para tener más, descárgalas en los ajustes de Android, en «Salida de texto a voz».';

  @override
  String get parentsSectionLook => 'Personaje';

  @override
  String get parentsLookSubtitle => 'Elige con el niño cómo se ve su compañero.';

  @override
  String get parentsLookBackground => 'Fondo';

  @override
  String get parentsLookColor => 'Color';

  @override
  String get parentsLookAntenna => 'Antena';

  @override
  String lookBackgroundName(String background) {
    String _temp0 = intl.Intl.selectLogic(background, {
      'daySky': 'Cielo de día',
      'sunset': 'Atardecer',
      'night': 'Noche',
      'forest': 'Bosque',
      'other': '–',
    });
    return '$_temp0';
  }

  @override
  String lookColorName(String color) {
    String _temp0 = intl.Intl.selectLogic(color, {
      'sunny': 'Amarillo',
      'mint': 'Menta',
      'berry': 'Frambuesa',
      'lavender': 'Lavanda',
      'other': '–',
    });
    return '$_temp0';
  }

  @override
  String lookAntennaName(String antennaTip) {
    String _temp0 = intl.Intl.selectLogic(antennaTip, {
      'ball': 'Bolita',
      'star': 'Estrella',
      'heart': 'Corazón',
      'flower': 'Flor',
      'other': '–',
    });
    return '$_temp0';
  }

  @override
  String get parentsSectionListening => 'Escucha';

  @override
  String get parentsHandsFreeTitle => 'Manos libres: «¡saca la foto!»';

  @override
  String get parentsHandsFreeSubtitle =>
      'Tras cada respuesta escucha unos segundos por si el niño pide una foto con la voz.';

  @override
  String get parentsAlwaysAudioTitle => 'Enviar siempre el audio al modelo';

  @override
  String get parentsAlwaysAudioSubtitle =>
      'Por defecto se usa el reconocimiento de voz del propio móvil, que es más rápido. Actívalo si el personaje no entiende bien al niño.';

  @override
  String get parentsSectionPrivacy => 'Privacidad';

  @override
  String get parentsSaveMemoriesTitle => 'Guardar recuerdos';

  @override
  String get parentsSaveMemoriesSubtitle => 'Guarda fotos y conversaciones solo en este móvil.';

  @override
  String parentsSavedMemoriesCount(int count) {
    return 'Guardados ahora: $count.';
  }

  @override
  String get parentsSaveMemoriesOffNote => 'Desactivado: todo se olvida al cerrar la sesión.';

  @override
  String get parentsClearHistoryTitle => 'Borrar historial';

  @override
  String get parentsClearHistorySubtitle => 'Borra la foto actual, la conversación y los recuerdos guardados.';

  @override
  String get parentsClearHistoryConfirmTitle => '¿Borrar el historial?';

  @override
  String get parentsClearHistoryConfirmBody => 'Se borrarán la conversación actual y todos los recuerdos guardados.';

  @override
  String get parentsHistoryCleared => 'Historial borrado';

  @override
  String get parentsConfirmDelete => 'Sí, borrar';

  @override
  String get parentsPermissionsTitle => 'Permisos de cámara y micrófono';

  @override
  String get parentsPermissionsSubtitle => 'Abre los ajustes del sistema si se denegaron.';

  @override
  String get parentsSectionModel => 'Modelo';

  @override
  String parentsModelOnDevice(String modelName) {
    return '$modelName (en el dispositivo)';
  }

  @override
  String get parentsModelSubtitle => 'Unos 2,4 GB. Borrarlo libera espacio; habrá que volver a descargarlo.';

  @override
  String get parentsDeleteModelConfirmTitle => '¿Borrar el modelo?';

  @override
  String get parentsDeleteModelConfirmBody => 'Habrá que descargar de nuevo unos 2,4 GB.';

  @override
  String get parentsDiagnosticsSubtitle => 'Tiempos de respuesta y detalle de cada turno.';

  @override
  String get parentsPrivacyFooter =>
      'Todo se procesa en el dispositivo. Ninguna foto, audio ni conversación se envía a internet. Solo el detector de caras de Google envía estadísticas de uso anónimas, sin imágenes.';

  @override
  String get diagnosticsTitle => 'Diagnóstico';

  @override
  String get diagnosticsClearTraces => 'Borrar trazas';

  @override
  String get diagnosticsModel => 'Modelo';

  @override
  String get diagnosticsVoice => 'Voz';

  @override
  String get diagnosticsHearing => 'Oído';

  @override
  String get diagnosticsCurrentPhoto => 'Foto actual';

  @override
  String get diagnosticsNoPhoto => 'no hay foto';

  @override
  String get diagnosticsContextUsed => 'Contexto ocupado';

  @override
  String diagnosticsTokens(String count) {
    return '$count tokens';
  }

  @override
  String get diagnosticsTurns => 'Turnos';

  @override
  String get diagnosticsMedianReaction => 'Reacción (mediana)';

  @override
  String get diagnosticsMedianTranscript => 'Texto listo (mediana)';

  @override
  String get diagnosticsMedianFirstToken => 'Primer token (mediana)';

  @override
  String get diagnosticsMedianFirstWord => 'Primera palabra (mediana)';

  @override
  String get diagnosticsMedianTotal => 'Total (mediana)';

  @override
  String get diagnosticsMedianPhotoPreparation => 'Foto al modelo (mediana)';

  @override
  String get diagnosticsTypedTestTitle => 'Probar con texto (mismo camino que la voz)';

  @override
  String get diagnosticsTypedTestHint => '¿Qué es esto?';

  @override
  String get diagnosticsNoTurns => 'Aún no hay turnos. Haz una foto o pregunta algo.';

  @override
  String get diagnosticsMemoryNote => 'Estos datos viven solo en la memoria del móvil y se borran al cerrar la app.';

  @override
  String get diagnosticsEngineTitle => 'Motor del modelo';

  @override
  String get diagnosticsEngineNote =>
      'Cada cambio recarga el modelo y vuelve a enviarle la foto. Borra las trazas antes de medir otra combinación.';

  @override
  String get diagnosticsEngineText => 'Texto';

  @override
  String get diagnosticsEnginePhoto => 'Foto';

  @override
  String get diagnosticsFullPrecisionTitle => 'Precisión completa (fp32)';

  @override
  String get diagnosticsFullPrecisionSubtitle =>
      'Solo GPU. Evita el texto corrupto en algunas GPU; carga más lento y usa más memoria.';

  @override
  String get diagnosticsLoadingModel => 'Cargando el modelo…';

  @override
  String diagnosticsEngineSummary(String textUnit, String photoUnit) {
    return 'texto $textUnit · foto $photoUnit';
  }

  @override
  String diagnosticsTraceTimes(String reaction, String firstWord, String total) {
    return 'reacción $reaction · 1.ª palabra $firstWord · total $total';
  }

  @override
  String get diagnosticsTraceEngine => 'Motor';

  @override
  String get diagnosticsTraceFacesHidden => 'Caras ocultas';

  @override
  String get diagnosticsTraceDetectorError => 'error del detector';

  @override
  String get diagnosticsTraceHeardBy => 'Oído por';

  @override
  String get diagnosticsTraceTranscriptReady => 'Texto listo';

  @override
  String get diagnosticsTracePhotoWait => 'Espera a la foto';

  @override
  String get diagnosticsTraceFirstToken => 'Primer token';

  @override
  String get diagnosticsTraceTranscript => 'Lo que oyó';

  @override
  String get diagnosticsTraceImageSent => 'Foto enviada';

  @override
  String get diagnosticsTraceNewConversation => 'Conversación nueva';

  @override
  String get diagnosticsTraceContextBefore => 'Contexto antes';

  @override
  String get diagnosticsTracePrompt => 'Prompt al modelo';

  @override
  String get diagnosticsTraceRawAnswer => 'Respuesta del modelo';

  @override
  String get diagnosticsTraceSpokenAnswer => 'Dicho al niño';

  @override
  String get diagnosticsTraceBlocked => 'Bloqueado';

  @override
  String get turnKindPhoto => 'foto';

  @override
  String get turnKindPhotoPreparation => 'foto al modelo';

  @override
  String get turnKindVoice => 'voz';

  @override
  String get turnKindTyped => 'texto';

  @override
  String get turnOutcomeInProgress => 'en curso';

  @override
  String get turnOutcomeCorrect => 'correcto';

  @override
  String get turnOutcomeInterrupted => 'interrumpido';

  @override
  String get turnOutcomeModelError => 'error del modelo';

  @override
  String get turnOutcomeCameraError => 'error de cámara';

  @override
  String get turnOutcomePressTooShort => 'pulsación corta';

  @override
  String get turnOutcomeNotHeard => 'no oído';

  @override
  String get turnOutcomePhotoCommand => 'orden de foto';

  @override
  String get turnOutcomeCancelled => 'cancelado';

  @override
  String get hearingMethodOnDevice => 'reconocedor local';

  @override
  String get hearingMethodAudio => 'audio al modelo';

  @override
  String get hearingMethodTyped => 'texto escrito';

  @override
  String get semanticsStop => 'Parar';

  @override
  String get semanticsEar => 'Oreja: mantén pulsado para hablar';

  @override
  String get semanticsEye => 'Ojo: hacer una foto';

  @override
  String get semanticsParentGate => 'Zona de padres: mantener pulsado tres segundos';

  @override
  String get next => 'Siguiente';

  @override
  String get check => 'Comprobar';

  @override
  String get parentSetupTitle => 'Configuración para adultos';

  @override
  String get parentSetupIntro =>
      'Antes de que el niño use Co-Mundo, indica su edad y elige un PIN que solo conozcan los adultos. Mientras tanto, el modelo sigue descargándose.';

  @override
  String get parentSetupAgeQuestion => '¿Cuántos años tiene el niño?';

  @override
  String get parentSetupAgeHelp =>
      'Las respuestas adaptan sus palabras y su longitud a esta edad: un niño de 4 años no entiende las mismas palabras que uno de 10. Puedes cambiarla después en la zona de padres.';

  @override
  String get pinCreateTitle => 'Elige un PIN de 4 cifras';

  @override
  String get pinCreateHelp =>
      'Protege la zona de padres. No uses el código de desbloqueo del móvil ni secuencias fáciles como 1234.';

  @override
  String get pinConfirmTitle => 'Repite el PIN';

  @override
  String get pinConfirmHelp => 'Así nos aseguramos de que no hay erratas.';

  @override
  String get pinTooObvious => 'Ese PIN es muy fácil de adivinar. Elige otro.';

  @override
  String get pinMismatch => 'Los PIN no coinciden. Empieza de nuevo.';

  @override
  String get pinSaved => 'PIN guardado';

  @override
  String get pinEnterTitle => 'Introduce el PIN de padres';

  @override
  String pinWrong(int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: 'PIN incorrecto. Quedan $remaining intentos.',
      one: 'PIN incorrecto. Queda 1 intento.',
    );
    return '$_temp0';
  }

  @override
  String pinLocked(int seconds) {
    return 'Demasiados intentos. Vuelve a probar en $seconds s.';
  }

  @override
  String get pinForgot => '¿Has olvidado el PIN?';

  @override
  String get pinChallengeTitle => 'Solo para adultos';

  @override
  String pinChallengeQuestion(int left, int right) {
    return 'Para crear un PIN nuevo, calcula: $left × $right';
  }

  @override
  String get pinChallengeHint => 'Resultado';

  @override
  String get pinChallengeWrong => 'Ese no es el resultado correcto.';

  @override
  String get parentsSectionChild => 'Niño';

  @override
  String get parentsChildAgeTitle => 'Edad del niño';

  @override
  String get parentsChildAgeSubtitle => 'Las respuestas adaptan sus palabras y su longitud a esta edad.';

  @override
  String get parentsChangePinTitle => 'Cambiar el PIN';

  @override
  String get parentsChangePinSubtitle => 'El PIN protege esta zona.';

  @override
  String semanticsPinDigits(int entered, int total) {
    return '$entered de $total cifras introducidas';
  }

  @override
  String get semanticsDeleteDigit => 'Borrar cifra';

  @override
  String semanticsChildAge(int age) {
    return '$age años';
  }

  @override
  String get tutorialSkip => 'Saltar';

  @override
  String get tutorialBack => 'Atrás';

  @override
  String get tutorialListenAgain => 'Escuchar otra vez';

  @override
  String get tutorialFinish => 'Lo hemos hecho juntos';

  @override
  String get tutorialAdultTitle => 'Hacedlo juntos';

  @override
  String get tutorialAdultBody =>
      'Sentaos junto al niño para este tutorial corto (unos dos minutos). Co-Mundo explicará en voz alta cómo se usa y cómo usarlo con responsabilidad. Sube el volumen y pulsa Siguiente.';

  @override
  String get tutorialEyeTitle => 'Mi ojo';

  @override
  String get tutorialEyeBody =>
      'Pulsa mi ojo para hacer una foto de algo que quieras descubrir. Contaré hasta tres antes de hacerla.';

  @override
  String get tutorialPhotoTitle => 'Fotos que entiendo';

  @override
  String get tutorialPhotoBody =>
      'Para que sepa qué es, haz la foto de una sola cosa, en el centro, con buena luz y desde cerca.';

  @override
  String get photoTipGood => '¡Así sí!';

  @override
  String get photoTipDark => 'Poca luz';

  @override
  String get photoTipCluttered => 'Muchas cosas';

  @override
  String get photoTipFar => 'Muy lejos';

  @override
  String get tutorialEarTitle => 'Mi oreja';

  @override
  String get tutorialEarBody => 'Mantén pulsada mi oreja mientras me haces tu pregunta y suéltala cuando termines.';

  @override
  String get tutorialPeopleTitle => 'Las personas';

  @override
  String get tutorialPeopleBody =>
      'No hagas fotos a personas sin pedirles permiso antes. Si alguien sale en una foto, le taparé la cara.';

  @override
  String get tutorialDangerTitle => '¡Cuidado!';

  @override
  String get tutorialDangerBody =>
      'Si ves algo peligroso, como enchufes, fuego o medicinas, no lo toques y avisa a un adulto.';

  @override
  String get tutorialStopTitle => 'Para cuando quieras';

  @override
  String get tutorialStopBody => 'Si estoy hablando y quieres preguntar otra cosa, tócame o vuelve a pulsar mi oreja.';

  @override
  String get tutorialDoneTitle => '¡Listo!';

  @override
  String get tutorialDoneBody =>
      'Recuerda: Co-Mundo funciona sin internet y las fotos se olvidan al terminar la sesión, salvo que actives los recuerdos. Puedes repetir este tutorial desde la zona de padres.';

  @override
  String get parentsTutorialTitle => 'Repetir el tutorial';

  @override
  String get parentsTutorialSubtitle => 'Volved a verlo juntos con el niño.';

  @override
  String semanticsTutorialPage(int current, int total) {
    return 'Página $current de $total';
  }

  @override
  String get diagramPlantParts => 'Partes de una planta';

  @override
  String get diagramWaterCycle => 'El ciclo del agua';

  @override
  String get diagramInsectParts => 'Partes de un insecto';

  @override
  String get diagramButterflyLifeCycle => 'Cómo crece una mariposa';

  @override
  String get diagramBirdParts => 'Partes de un ave';

  @override
  String get diagramDayAndNight => 'El día y la noche';

  @override
  String get diagnosticsTraceDiagram => 'Dibujo enseñado';

  @override
  String get diagnosticsTraceNoDiagram => 'ninguno';

  @override
  String semanticsDiagram(String name) {
    return 'Dibujo: $name. Toca para verlo en grande';
  }

  @override
  String get diagramLabelFlower => 'Flor';

  @override
  String get diagramLabelLeaves => 'Hojas';

  @override
  String get diagramLabelStem => 'Tallo';

  @override
  String get diagramLabelRoots => 'Raíces';

  @override
  String get diagramLabelSun => 'Sol';

  @override
  String get diagramLabelVapour => 'Vapor';

  @override
  String get diagramLabelCloud => 'Nube';

  @override
  String get diagramLabelRain => 'Lluvia';

  @override
  String get diagramLabelRiver => 'Río';

  @override
  String get diagramLabelSea => 'Mar';

  @override
  String get diagramLabelAntennae => 'Antenas';

  @override
  String get diagramLabelHead => 'Cabeza';

  @override
  String get diagramLabelThorax => 'Tórax';

  @override
  String get diagramLabelAbdomen => 'Abdomen';

  @override
  String get diagramLabelLegs => 'Patas';

  @override
  String get diagramLabelEgg => 'Huevos';

  @override
  String get diagramLabelCaterpillar => 'Oruga';

  @override
  String get diagramLabelChrysalis => 'Crisálida';

  @override
  String get diagramLabelButterfly => 'Mariposa';

  @override
  String get diagramLabelBeak => 'Pico';

  @override
  String get diagramLabelWing => 'Ala';

  @override
  String get diagramLabelTail => 'Cola';

  @override
  String get diagramLabelFeet => 'Patas';

  @override
  String get diagramLabelDay => 'Día';

  @override
  String get diagramLabelNight => 'Noche';

  @override
  String get diagramLabelEarthTurns => 'La Tierra gira';

  @override
  String get semanticsCloseDiagram => 'Cerrar el dibujo';

  @override
  String get toolBenchmarkTitle => 'Prueba de herramientas';

  @override
  String toolBenchmarkNote(int count) {
    return 'Lanza $count preguntas escritas, cada una en una conversación nueva y sin foto, y comprueba si se enseña el dibujo correcto. Tarda unos minutos; después la conversación del niño se reabre con su foto.';
  }

  @override
  String get toolBenchmarkRun => 'Lanzar prueba';

  @override
  String get toolBenchmarkCopy => 'Copiar resultados';

  @override
  String get toolBenchmarkCopied => 'Resultados copiados. Pégalos en una hoja de cálculo o en el informe.';

  @override
  String toolBenchmarkProgress(int done, int total) {
    return '$done de $total';
  }

  @override
  String get toolBenchmarkAccuracy => 'Acierto';

  @override
  String toolBenchmarkAccuracyValue(int correct, int total, String percent) {
    return '$correct de $total ($percent %)';
  }

  @override
  String get toolBenchmarkDiagramWhenExpected => 'Dibujo correcto cuando tocaba';

  @override
  String get toolBenchmarkDiagramWhenNotExpected => 'Dibujo cuando no tocaba';

  @override
  String toolBenchmarkCountValue(int count, int total) {
    return '$count de $total';
  }

  @override
  String get toolBenchmarkMedianDiagram => 'Tiempo hasta el dibujo (mediana)';

  @override
  String toolBenchmarkExpectedGot(String expected, String got) {
    return 'esperado: $expected · obtenido: $got';
  }

  @override
  String get toolBenchmarkModelError => 'error del modelo';

  @override
  String get photoBenchmarkTitle => 'Prueba con fotos';

  @override
  String photoBenchmarkNote(int count, String question) {
    return 'Elige hasta $count fotos de la galería. Cada una pasa por el mismo camino que una foto de la cámara (con las caras pixeladas) y se pregunta «$question» en una conversación nueva. Marca tú si cada respuesta es correcta. Las fotos no se guardan; después la conversación del niño se reabre con su foto.';
  }

  @override
  String get photoBenchmarkPick => 'Elegir fotos y lanzar';

  @override
  String get photoBenchmarkNothingPicked => 'No se ha elegido ninguna foto.';

  @override
  String get photoBenchmarkJudged => 'Valoradas';

  @override
  String get photoBenchmarkHiddenFaces => 'Caras pixeladas';

  @override
  String get photoBenchmarkDiagrams => 'Fotos con dibujo';

  @override
  String photoBenchmarkPhotoNumber(int number) {
    return 'Foto $number';
  }

  @override
  String photoBenchmarkFacesInPhoto(int count) {
    return 'caras pixeladas: $count';
  }

  @override
  String photoBenchmarkTimes(String photo, String firstToken, String total) {
    return 'foto $photo · primer token $firstToken · total $total';
  }

  @override
  String get photoBenchmarkFailed => 'No se pudo procesar la foto';

  @override
  String get photoBenchmarkMarkCorrect => 'Respuesta correcta';

  @override
  String get photoBenchmarkMarkWrong => 'Respuesta incorrecta';
}

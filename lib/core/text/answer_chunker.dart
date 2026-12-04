// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Troceado de la respuesta del modelo en fragmentos que se pueden decir ya.

/// Troceado de la respuesta del modelo en fragmentos que se pueden decir ya.
library;

import '../safety/safety_guard.dart';
import 'speech_text_cleaner.dart';

/// Convierte los tokens del modelo en fragmentos listos para la síntesis de
/// voz, pasando antes cada frase por el [SafetyGuard] del idioma de la conversación.
///
/// - El primer fragmento sale en cuanto hay unas pocas palabras, sin esperar a
///   la frase completa: es lo que más reduce el tiempo hasta oír al personaje.
/// - Los siguientes salen por cláusulas (comas, puntos…), que suenan naturales.
/// - Una frase que el filtro bloquea no se dice ni se muestra. Tampoco una con
///   letras de otro alfabeto, que indica que el modelo ha generado texto corrupto.
class AnswerChunker {
  /// Crea un troceador.
  ///
  /// [safetyGuard] son las reglas del idioma de la respuesta. Es obligatorio:
  /// un valor por defecto dejaría sin filtro, sin que se note, cualquier
  /// idioma distinto de ese. [conversationContext] es el texto previo de la
  /// conversación; sirve para saber si ya se está hablando de fluidos corporales.
  AnswerChunker({
    required SafetyGuard safetyGuard,
    String conversationContext = '',
    this.firstChunkMaxWords = 4,
    this.chunkMaxWords = 12,
  }) : _safetyGuard = safetyGuard,
       _bodilyFluidTopic = safetyGuard.mentionsBodilyFluids(conversationContext);

  final SafetyGuard _safetyGuard;

  /// Palabras máximas del primer fragmento antes de forzar un corte.
  final int firstChunkMaxWords;

  /// Palabras máximas de los fragmentos siguientes antes de forzar un corte.
  final int chunkMaxWords;

  /// Fin de frase: punto, exclamación, interrogación o puntos suspensivos.
  static final RegExp _sentenceEnd = RegExp(r'[.!?…]+["»”)]*(?=\s)');

  /// Fin de cláusula: coma, punto y coma, dos puntos o raya.
  static final RegExp _clauseEnd = RegExp(r'[,;:]+(?=\s)|\s[—–]\s');

  /// Palabras tras las que no conviene cortar porque la idea aún no está dicha.
  static const Set<String> _danglingWords = {
    'a',
    'al',
    'de',
    'del',
    'el',
    'la',
    'los',
    'las',
    'un',
    'una',
    'y',
    'o',
    'que',
    'en',
    'con',
    'por',
    'para',
    'te',
    'se',
    'lo',
    'le',
    'me',
    'mi',
    'tu',
    'su',
    'es',
    'muy',
    'más',
    'no',
    'puedes',
    'quieres',
    'gustaría',
    'podrías',
    'vamos',
    'prueba',
    'intenta',
    'sabes',
    'ese',
    'esa',
    'este',
    'esta',
    'si',
    'como',
  };

  String _pendingText = '';
  String _currentSentencePrefix = '';
  bool _currentSentenceBlocked = false;
  bool _anyChunkEmitted = false;
  bool _bodilyFluidTopic;
  final StringBuffer _visibleText = StringBuffer();

  /// Frases bloqueadas por el filtro (para el diagnóstico).
  final List<String> blockedSentences = [];

  /// Texto seguro emitido hasta ahora, que es lo que muestra la burbuja.
  String get visibleText => _visibleText.toString().trim();

  /// Añade [token] y devuelve los fragmentos que ya se pueden decir.
  List<String> add(String token) {
    _pendingText += token;
    return _drain(isEndOfStream: false);
  }

  /// Señala el fin de la respuesta y devuelve lo que quede pendiente.
  List<String> close() => _drain(isEndOfStream: true);

  List<String> _drain({required bool isEndOfStream}) {
    final readyChunks = <String>[];
    while (true) {
      final sentenceMatch = _sentenceEnd.firstMatch(_pendingText);
      if (sentenceMatch != null) {
        _emit(_pendingText.substring(0, sentenceMatch.end), readyChunks, endsSentence: true);
        _pendingText = _pendingText.substring(sentenceMatch.end);
        continue;
      }
      if (isEndOfStream) {
        if (_pendingText.trim().isNotEmpty) _emit(_pendingText, readyChunks, endsSentence: true);
        _pendingText = '';
        return readyChunks;
      }
      final clauseMatch = _clauseEnd.firstMatch(_pendingText);
      final minimumClauseWords = _anyChunkEmitted ? 3 : 2;
      if (clauseMatch != null && _countWords(_pendingText.substring(0, clauseMatch.end)) >= minimumClauseWords) {
        _emit(_pendingText.substring(0, clauseMatch.end), readyChunks, endsSentence: false);
        _pendingText = _pendingText.substring(clauseMatch.end);
        continue;
      }
      if (_shouldForceCut()) {
        _emit(_pendingText, readyChunks, endsSentence: false);
        _pendingText = '';
        continue;
      }
      return readyChunks;
    }
  }

  /// Corta a la fuerza si el texto pendiente supera el límite de palabras,
  /// siempre en un espacio y nunca tras una palabra «colgante».
  bool _shouldForceCut() {
    final wordLimit = _anyChunkEmitted ? chunkMaxWords : firstChunkMaxWords;
    if (_countWords(_pendingText) <= wordLimit) return false;
    if (!RegExp(r'\s$').hasMatch(_pendingText)) return false;
    final lastWord = _pendingText
        .trim()
        .split(RegExp(r'\s+'))
        .last
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-záéíóúüñ]'), '');
    return !_danglingWords.contains(lastWord);
  }

  void _emit(String piece, List<String> readyChunks, {required bool endsSentence}) {
    final sentenceSoFar = _currentSentencePrefix + piece;
    if (_safetyGuard.mentionsBodilyFluids(sentenceSoFar)) _bodilyFluidTopic = true;
    final isCorrupted = SpeechTextCleaner.containsForeignScript(sentenceSoFar);
    if (!_currentSentenceBlocked &&
        (isCorrupted || _safetyGuard.isUnsafe(sentenceSoFar, bodilyFluidTopic: _bodilyFluidTopic))) {
      _currentSentenceBlocked = true;
      blockedSentences.add(sentenceSoFar.trim());
    }
    if (!_currentSentenceBlocked && piece.trim().isNotEmpty) {
      readyChunks.add(piece.trim());
      _visibleText.write(piece);
      _anyChunkEmitted = true;
    }
    if (endsSentence) {
      _currentSentencePrefix = '';
      _currentSentenceBlocked = false;
    } else {
      _currentSentencePrefix = sentenceSoFar;
    }
  }

  static int _countWords(String text) => text.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;
}

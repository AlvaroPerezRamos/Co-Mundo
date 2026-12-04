// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Escucha sin manos de la orden «saca la foto».

/// Escucha sin manos de la orden «saca la foto».
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/config/interaction_timings.dart';
import '../../domain/ports/speech_recognizer.dart';

/// Escucha durante un tiempo tras cada respuesta por si el niño pide una foto
/// con la voz.
///
/// El reconocedor corta tras unos segundos de silencio; mientras dure la
/// ventana de escucha, el oyente lo vuelve a abrir. Si el reconocedor falla
/// varias veces seguidas, se desactiva durante la sesión para no estar
/// pitando en bucle.
class PhotoCommandListener {
  /// Crea el oyente sobre [_speechRecognizer].
  PhotoCommandListener({
    required this._speechRecognizer,
    this.listeningWindow = InteractionTimings.photoCommandWindow,
    this.maximumConsecutiveFailures = 3,
  }) {
    _speechRecognizer.stoppedCount.addListener(_handleRecognizerStopped);
  }

  /// Tiempo que se escucha tras cada [arm].
  final Duration listeningWindow;

  /// Fallos seguidos tras los que el oyente se desactiva durante la sesión.
  final int maximumConsecutiveFailures;

  /// Una escucha que termina antes de este tiempo sin oír nada cuenta como fallo.
  static const Duration _minimumHealthyListen = Duration(milliseconds: 1500);

  /// Pausa antes de reabrir la escucha.
  static const Duration _restartDelay = Duration(milliseconds: 500);

  final SpeechRecognizer _speechRecognizer;
  bool _armed = false;
  bool _listeningForCommand = false;
  bool _heardSomething = false;
  int _consecutiveFailures = 0;
  DateTime _windowEnd = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _listenStartedAt = DateTime.fromMillisecondsSinceEpoch(0);
  String _localeTag = 'es-ES';
  bool Function(String heardText) _isPhotoCommand = _neverACommand;
  VoidCallback _onPhotoCommand = _doNothing;
  bool Function() _canListen = _neverListen;

  static bool _neverACommand(String heardText) => false;
  static void _doNothing() {}
  static bool _neverListen() => false;

  /// Indica si el oyente sigue activo en esta sesión.
  bool get isEnabled => _consecutiveFailures < maximumConsecutiveFailures;

  /// Empieza (o prolonga) la ventana de escucha.
  ///
  /// [canListen] se consulta antes de cada apertura del reconocedor: debe
  /// devolver `false` mientras el personaje habla o el niño hace otra cosa.
  void arm({
    required String localeTag,
    required bool Function(String heardText) isPhotoCommand,
    required VoidCallback onPhotoCommand,
    required bool Function() canListen,
  }) {
    if (!isEnabled) return;
    _localeTag = localeTag;
    _isPhotoCommand = isPhotoCommand;
    _onPhotoCommand = onPhotoCommand;
    _canListen = canListen;
    _armed = true;
    _windowEnd = DateTime.now().add(listeningWindow);
    unawaited(_listenIfPossible());
  }

  /// Detiene la escucha (el niño ha tocado algo o la app pasa a segundo plano).
  Future<void> disarm() async {
    _armed = false;
    if (_listeningForCommand) {
      _listeningForCommand = false;
      await _speechRecognizer.cancel();
    }
  }

  /// Vuelve a habilitar el oyente tras una sesión nueva.
  void resetSession() => _consecutiveFailures = 0;

  Future<void> _listenIfPossible() async {
    if (!_armed || !isEnabled || DateTime.now().isAfter(_windowEnd)) return;
    if (_listeningForCommand || _speechRecognizer.isListening || !_canListen()) return;
    _listeningForCommand = true;
    _heardSomething = false;
    _listenStartedAt = DateTime.now();
    final started = await _speechRecognizer.startShortListening(
      localeTag: _localeTag,
      onPartialTranscript: _handlePartialTranscript,
    );
    if (!started) {
      _listeningForCommand = false;
      _consecutiveFailures++;
    }
  }

  void _handlePartialTranscript(String partialTranscript) {
    if (!_armed || !_listeningForCommand) return;
    if (partialTranscript.trim().isNotEmpty) _heardSomething = true;
    if (_isPhotoCommand(partialTranscript)) {
      _armed = false;
      _onPhotoCommand();
    }
  }

  void _handleRecognizerStopped() {
    if (!_listeningForCommand) return;
    _listeningForCommand = false;
    final listenDuration = DateTime.now().difference(_listenStartedAt);
    final failedQuickly = !_heardSomething && listenDuration < _minimumHealthyListen;
    _consecutiveFailures = failedQuickly ? _consecutiveFailures + 1 : 0;
    if (_armed) {
      Future.delayed(_restartDelay, _listenIfPossible);
    }
  }

  /// Deja de observar al reconocedor.
  void dispose() {
    _armed = false;
    _speechRecognizer.stoppedCount.removeListener(_handleRecognizerStopped);
  }
}

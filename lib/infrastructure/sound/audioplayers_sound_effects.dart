// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [SoundEffects] con `audioplayers`.

/// Implementación de [SoundEffects] con `audioplayers`.
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../domain/ports/sound_effects.dart';

/// Efectos de sonido cargados desde `assets/sounds/`.
///
/// Cada efecto tiene su propio reproductor para que puedan solaparse.
class AudioplayersSoundEffects implements SoundEffects {
  final AudioPlayer _shutterPlayer = AudioPlayer();
  final AudioPlayer _countdownPlayer = AudioPlayer();
  final AudioPlayer _listeningPlayer = AudioPlayer();
  bool _initialized = false;

  List<AudioPlayer> get _allPlayers => [_shutterPlayer, _countdownPlayer, _listeningPlayer];

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    for (final player in _allPlayers) {
      try {
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
      } on Exception catch (error) {
        debugPrint('Preparación del audio: $error');
      }
    }
  }

  Future<void> _play(AudioPlayer player, String assetFileName) async {
    try {
      await player.stop();
      await player.play(AssetSource('sounds/$assetFileName'));
    } on Exception catch (error) {
      debugPrint('Sonido $assetFileName: $error');
    }
  }

  @override
  Future<void> playShutter() => _play(_shutterPlayer, 'pah.wav');

  @override
  Future<void> playCountdownTick() => _play(_countdownPlayer, 'tic.wav');

  @override
  Future<void> playListeningStart() => _play(_listeningPlayer, 'plin.wav');

  @override
  Future<void> dispose() async {
    await Future.wait([for (final player in _allPlayers) player.dispose()]);
  }
}

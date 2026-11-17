import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Efectos cortos del personaje: «pah» (foto), «tic» (cuenta atrás) y
/// «plin» (empieza a escuchar). Los WAV viven en assets/sounds/.
class SoundService {
  final AudioPlayer _pahPlayer = AudioPlayer();
  final AudioPlayer _ticPlayer = AudioPlayer();
  final AudioPlayer _plinPlayer = AudioPlayer();

  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    for (final p in [_pahPlayer, _ticPlayer, _plinPlayer]) {
      try {
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
      } catch (e) {
        debugPrint('audio init: $e');
      }
    }
  }

  Future<void> _play(AudioPlayer player, String file) async {
    try {
      await player.stop();
      await player.play(AssetSource('sounds/$file'));
    } catch (e) {
      debugPrint('audio $file: $e');
    }
  }

  Future<void> pah() => _play(_pahPlayer, 'pah.wav');
  Future<void> tic() => _play(_ticPlayer, 'tic.wav');
  Future<void> plin() => _play(_plinPlayer, 'plin.wav');

  Future<void> dispose() async {
    await Future.wait([_pahPlayer.dispose(), _ticPlayer.dispose(), _plinPlayer.dispose()]);
  }
}

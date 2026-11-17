import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/capture_service.dart';
import '../services/memory_store.dart';
import '../services/model_service.dart';
import '../services/sound_service.dart';
import '../services/voice_service.dart';

/// Se sobrescribe en main() con la instancia ya cargada.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider sin inicializar'),
);

final modelServiceProvider = Provider<ModelService>((ref) => ModelService());

final voiceServiceProvider = Provider<VoiceService>((ref) {
  final v = VoiceService();
  ref.onDispose(v.dispose);
  return v;
});

final captureServiceProvider = Provider<CaptureService>((ref) {
  final c = CaptureService();
  ref.onDispose(c.dispose);
  return c;
});

final soundServiceProvider = Provider<SoundService>((ref) {
  final s = SoundService()..init();
  ref.onDispose(s.dispose);
  return s;
});

final memoryStoreProvider = Provider<MemoryStore>((ref) => MemoryStore());

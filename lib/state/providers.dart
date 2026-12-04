// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Raíz de composición: aquí se decide qué implementación tiene cada contrato.

/// Raíz de composición: aquí se decide qué implementación tiene cada contrato.
///
/// Es el único archivo de la app que conoce a la vez los contratos de
/// `domain/ports` y sus implementaciones de `infrastructure`. Los tests
/// sustituyen estos proveedores por dobles con `overrideWithValue`.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../application/conversation/conversation_service.dart';
import '../application/listening/hearing_strategy.dart';
import '../application/listening/photo_command_listener.dart';
import '../application/media/photo_privacy_filter.dart';
import '../domain/models/voice_option.dart';
import '../domain/ports/face_detector.dart';
import '../domain/ports/language_model.dart';
import '../domain/ports/memory_repository.dart';
import '../domain/ports/network_status.dart';
import '../domain/ports/photo_camera.dart';
import '../domain/ports/photo_library.dart';
import '../domain/ports/sound_effects.dart';
import '../domain/ports/speech_recognizer.dart';
import '../domain/ports/speech_synthesizer.dart';
import '../domain/ports/system_settings.dart';
import '../domain/ports/voice_recorder.dart';
import '../infrastructure/capture/device_photo_camera.dart';
import '../infrastructure/capture/device_voice_recorder.dart';
import '../infrastructure/capture/image_picker_photo_library.dart';
import '../infrastructure/capture/permission_handler_system_settings.dart';
import '../infrastructure/model/gemma_language_model.dart';
import '../infrastructure/network/connectivity_network_status.dart';
import '../infrastructure/sound/audioplayers_sound_effects.dart';
import '../infrastructure/speech/device_speech_recognizer.dart';
import '../infrastructure/speech/flutter_tts_speech_synthesizer.dart';
import '../infrastructure/storage/file_memory_repository.dart';
import '../infrastructure/vision/mlkit_face_detector.dart';
import 'settings_controller.dart';

/// Preferencias del dispositivo. Se sobrescribe en `main()` con la instancia ya cargada.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider debe sobrescribirse en main()'),
);

/// Modelo de lenguaje y visión.
///
/// Arranca con la configuración de motor guardada; los cambios posteriores los
/// aplica `BuddyController` con `configureEngine`, sin recrear el proveedor.
final languageModelProvider = Provider<LanguageModel>(
  (ref) => GemmaLanguageModel(
    preferences: ref.watch(sharedPreferencesProvider),
    engineSettings: ref.read(settingsProvider).engineSettings,
  ),
);

/// Voz del personaje.
final speechSynthesizerProvider = Provider<SpeechSynthesizer>((ref) {
  final speechSynthesizer = FlutterTtsSpeechSynthesizer();
  ref.onDispose(speechSynthesizer.dispose);
  return speechSynthesizer;
});

/// Voces sin conexión instaladas para un idioma, de mejor a peor.
///
/// Se libera al cerrar la zona de padres, así que al volver a abrirla aparecen
/// las voces que el adulto haya instalado entretanto en los ajustes de Android.
final offlineVoicesProvider = FutureProvider.autoDispose.family<List<VoiceOption>, String>(
  (ref, localeTag) => ref.watch(speechSynthesizerProvider).offlineVoices(localeTag),
);

/// Reconocimiento de voz en el dispositivo.
final speechRecognizerProvider = Provider<SpeechRecognizer>((ref) {
  final speechRecognizer = DeviceSpeechRecognizer();
  ref.onDispose(speechRecognizer.dispose);
  return speechRecognizer;
});

/// Cámara.
final photoCameraProvider = Provider<PhotoCamera>((ref) {
  final photoCamera = DevicePhotoCamera();
  ref.onDispose(photoCamera.dispose);
  return photoCamera;
});

/// Galería del móvil (solo para la prueba con fotos del diagnóstico).
final photoLibraryProvider = Provider<PhotoLibrary>((ref) => ImagePickerPhotoLibrary());

/// Micrófono.
final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final voiceRecorder = DeviceVoiceRecorder();
  ref.onDispose(voiceRecorder.dispose);
  return voiceRecorder;
});

/// Detector de caras.
final faceDetectorProvider = Provider<FaceDetector>((ref) {
  final faceDetector = MlkitFaceDetector();
  ref.onDispose(faceDetector.dispose);
  return faceDetector;
});

/// Pixelado de las caras de la foto.
final photoPrivacyFilterProvider = Provider<PhotoPrivacyFilter>(
  (ref) => PhotoPrivacyFilter(faceDetector: ref.watch(faceDetectorProvider)),
);

/// Efectos de sonido.
final soundEffectsProvider = Provider<SoundEffects>((ref) {
  final soundEffects = AudioplayersSoundEffects();
  ref.onDispose(soundEffects.dispose);
  return soundEffects;
});

/// Recuerdos guardados.
final memoryRepositoryProvider = Provider<MemoryRepository>((ref) => FileMemoryRepository());

/// Estado de la red.
final networkStatusProvider = Provider<NetworkStatus>((ref) => ConnectivityNetworkStatus());

/// Ajustes del sistema.
final systemSettingsProvider = Provider<SystemSettings>((ref) => PermissionHandlerSystemSettings());

/// Conversación con el modelo.
final conversationServiceProvider = Provider<ConversationService>(
  (ref) => ConversationService(languageModel: ref.watch(languageModelProvider)),
);

/// Selección de la forma de escuchar al niño.
final hearingStrategySelectorProvider = Provider<HearingStrategySelector>(
  (ref) => HearingStrategySelector(
    speechRecognizer: ref.watch(speechRecognizerProvider),
    voiceRecorder: ref.watch(voiceRecorderProvider),
  ),
);

/// Escucha sin manos de la orden «saca la foto».
final photoCommandListenerProvider = Provider<PhotoCommandListener>((ref) {
  final photoCommandListener = PhotoCommandListener(speechRecognizer: ref.watch(speechRecognizerProvider));
  ref.onDispose(photoCommandListener.dispose);
  return photoCommandListener;
});

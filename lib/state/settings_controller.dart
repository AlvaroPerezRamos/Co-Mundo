// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Preferencias que el adulto ajusta en la zona de padres.

/// Preferencias que el adulto ajusta en la zona de padres.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/listening/hearing_strategy.dart';
import '../core/language/app_language.dart';
import '../domain/models/buddy_look.dart';
import '../domain/models/child_age.dart';
import '../domain/models/engine_settings.dart';
import 'providers.dart';

/// Preferencias de la app.
final class AppSettings {
  /// Crea unas preferencias. Los valores por defecto son los de la primera ejecución.
  const AppSettings({
    this.speechRate = 0.45,
    this.voiceName,
    this.buddyLook = const BuddyLook(),
    this.language = AppLanguage.defaultLanguage,
    this.saveMemories = false,
    this.handsFree = true,
    this.hearingPreference = HearingPreference.automatic,
    this.engineSettings = const EngineSettings(),
    this.childAge,
    this.tutorialCompleted = false,
  });

  /// Velocidad de la voz (0,25 lenta – 0,7 rápida).
  final double speechRate;

  /// Voz local que eligió el adulto, o `null` para que la app use la mejor
  /// instalada.
  ///
  /// Es el identificador interno del motor de voz. Si deja de estar instalada,
  /// la app vuelve sola a la mejor disponible.
  final String? voiceName;

  /// Fondo, color del cuerpo y remate de la antena del personaje.
  final BuddyLook buddyLook;

  /// Idioma de la conversación.
  final AppLanguage language;

  /// Si se guardan las fotos y conversaciones en el móvil.
  final bool saveMemories;

  /// Si tras cada respuesta se escucha la orden «saca la foto».
  final bool handsFree;

  /// Cómo llega la pregunta al modelo.
  final HearingPreference hearingPreference;

  /// Dónde y cómo se ejecuta el modelo (se cambia desde el diagnóstico).
  final EngineSettings engineSettings;

  /// Edad del niño que indicó el adulto, o `null` si aún no la ha indicado.
  ///
  /// Mientras sea `null` la app pide al adulto que la configure antes de usarse.
  final int? childAge;

  /// Si el niño ya ha hecho el tutorial de uso responsable con un adulto.
  ///
  /// Mientras sea `false`, la app muestra el tutorial antes de la pantalla del niño.
  final bool tutorialCompleted;

  /// Edad con la que se adapta el lenguaje: la indicada o, si falta, [ChildAge.assumed].
  int get effectiveChildAge => childAge ?? ChildAge.assumed;

  /// Copia con los campos indicados cambiados.
  ///
  /// [voiceName] se pasa como función para poder volver a `null` (voz
  /// automática): `copyWith(voiceName: () => null)`.
  AppSettings copyWith({
    double? speechRate,
    String? Function()? voiceName,
    BuddyLook? buddyLook,
    AppLanguage? language,
    bool? saveMemories,
    bool? handsFree,
    HearingPreference? hearingPreference,
    EngineSettings? engineSettings,
    int? childAge,
    bool? tutorialCompleted,
  }) => AppSettings(
    speechRate: speechRate ?? this.speechRate,
    voiceName: voiceName == null ? this.voiceName : voiceName(),
    buddyLook: buddyLook ?? this.buddyLook,
    language: language ?? this.language,
    saveMemories: saveMemories ?? this.saveMemories,
    handsFree: handsFree ?? this.handsFree,
    hearingPreference: hearingPreference ?? this.hearingPreference,
    engineSettings: engineSettings ?? this.engineSettings,
    childAge: childAge ?? this.childAge,
    tutorialCompleted: tutorialCompleted ?? this.tutorialCompleted,
  );
}

/// Carga y guarda las preferencias en `SharedPreferences`.
class SettingsController extends Notifier<AppSettings> {
  static const String _speechRateKey = 'co_mundo.speech_rate';
  static const String _voiceNameKey = 'co_mundo.voice_name';
  static const String _backgroundKey = 'co_mundo.look.background';
  static const String _buddyColorKey = 'co_mundo.look.color';
  static const String _antennaTipKey = 'co_mundo.look.antenna_tip';
  static const String _languageKey = 'co_mundo.language';
  static const String _saveMemoriesKey = 'co_mundo.save_memories';
  static const String _handsFreeKey = 'co_mundo.hands_free';
  static const String _hearingPreferenceKey = 'co_mundo.hearing_preference';
  static const String _textUnitKey = 'co_mundo.engine.text_unit';
  static const String _fullPrecisionKey = 'co_mundo.engine.full_precision';
  static const String _visionUnitKey = 'co_mundo.engine.vision_unit';
  static const String _childAgeKey = 'co_mundo.child_age';
  static const String _tutorialCompletedKey = 'co_mundo.tutorial_completed';

  @override
  AppSettings build() {
    final preferences = ref.read(sharedPreferencesProvider);
    const defaults = AppSettings();
    final storedHearingPreference = preferences.getString(_hearingPreferenceKey);
    final computeUnits = ComputeUnit.values.asNameMap();
    final defaultEngine = defaults.engineSettings;
    final storedChildAge = preferences.getInt(_childAgeKey);
    final defaultLook = defaults.buddyLook;
    return AppSettings(
      speechRate: preferences.getDouble(_speechRateKey) ?? defaults.speechRate,
      voiceName: preferences.getString(_voiceNameKey),
      // Un nombre desconocido (por ejemplo, de una versión futura) vuelve al aspecto por defecto.
      buddyLook: BuddyLook(
        background: SceneBackground.values.asNameMap()[preferences.getString(_backgroundKey)] ?? defaultLook.background,
        color: BuddyColor.values.asNameMap()[preferences.getString(_buddyColorKey)] ?? defaultLook.color,
        antennaTip: AntennaTip.values.asNameMap()[preferences.getString(_antennaTipKey)] ?? defaultLook.antennaTip,
      ),
      language: AppLanguage.fromLocaleTag(preferences.getString(_languageKey)),
      saveMemories: preferences.getBool(_saveMemoriesKey) ?? defaults.saveMemories,
      handsFree: preferences.getBool(_handsFreeKey) ?? defaults.handsFree,
      hearingPreference: HearingPreference.values.asNameMap()[storedHearingPreference] ?? defaults.hearingPreference,
      engineSettings: EngineSettings(
        textUnit: computeUnits[preferences.getString(_textUnitKey)] ?? defaultEngine.textUnit,
        fullPrecision: preferences.getBool(_fullPrecisionKey) ?? defaultEngine.fullPrecision,
        visionUnit: computeUnits[preferences.getString(_visionUnitKey)] ?? defaultEngine.visionUnit,
      ),
      childAge: storedChildAge == null ? null : ChildAge.clamp(storedChildAge),
      tutorialCompleted: preferences.getBool(_tutorialCompletedKey) ?? defaults.tutorialCompleted,
    );
  }

  /// Aplica [change] a las preferencias actuales y las guarda.
  Future<void> update(AppSettings Function(AppSettings current) change) async {
    state = change(state);
    final preferences = ref.read(sharedPreferencesProvider);
    await preferences.setDouble(_speechRateKey, state.speechRate);
    final voiceName = state.voiceName;
    if (voiceName == null) {
      await preferences.remove(_voiceNameKey);
    } else {
      await preferences.setString(_voiceNameKey, voiceName);
    }
    await preferences.setString(_backgroundKey, state.buddyLook.background.name);
    await preferences.setString(_buddyColorKey, state.buddyLook.color.name);
    await preferences.setString(_antennaTipKey, state.buddyLook.antennaTip.name);
    await preferences.setString(_languageKey, state.language.localeTag);
    await preferences.setBool(_saveMemoriesKey, state.saveMemories);
    await preferences.setBool(_handsFreeKey, state.handsFree);
    await preferences.setString(_hearingPreferenceKey, state.hearingPreference.name);
    await preferences.setString(_textUnitKey, state.engineSettings.textUnit.name);
    await preferences.setBool(_fullPrecisionKey, state.engineSettings.fullPrecision);
    await preferences.setString(_visionUnitKey, state.engineSettings.visionUnit.name);
    final childAge = state.childAge;
    if (childAge != null) await preferences.setInt(_childAgeKey, childAge);
    await preferences.setBool(_tutorialCompletedKey, state.tutorialCompleted);
  }
}

/// Preferencias de la app.
final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

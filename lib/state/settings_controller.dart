/// Preferencias que el adulto ajusta en la zona de padres.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/listening/hearing_strategy.dart';
import '../core/language/app_language.dart';
import 'providers.dart';

/// Preferencias de la app.
final class AppSettings {
  /// Crea unas preferencias. Los valores por defecto son los de la primera ejecución.
  const AppSettings({
    this.speechRate = 0.45,
    this.language = AppLanguage.spanishSpain,
    this.saveMemories = false,
    this.handsFree = true,
    this.hearingPreference = HearingPreference.automatic,
  });

  /// Velocidad de la voz (0,25 lenta – 0,7 rápida).
  final double speechRate;

  /// Idioma de la conversación.
  final AppLanguage language;

  /// Si se guardan las fotos y conversaciones en el móvil.
  final bool saveMemories;

  /// Si tras cada respuesta se escucha la orden «saca la foto».
  final bool handsFree;

  /// Cómo llega la pregunta al modelo.
  final HearingPreference hearingPreference;

  /// Copia con los campos indicados cambiados.
  AppSettings copyWith({
    double? speechRate,
    AppLanguage? language,
    bool? saveMemories,
    bool? handsFree,
    HearingPreference? hearingPreference,
  }) =>
      AppSettings(
        speechRate: speechRate ?? this.speechRate,
        language: language ?? this.language,
        saveMemories: saveMemories ?? this.saveMemories,
        handsFree: handsFree ?? this.handsFree,
        hearingPreference: hearingPreference ?? this.hearingPreference,
      );
}

/// Carga y guarda las preferencias en `SharedPreferences`.
class SettingsController extends Notifier<AppSettings> {
  static const String _speechRateKey = 'co_mundo.speech_rate';
  static const String _languageKey = 'co_mundo.language';
  static const String _saveMemoriesKey = 'co_mundo.save_memories';
  static const String _handsFreeKey = 'co_mundo.hands_free';
  static const String _hearingPreferenceKey = 'co_mundo.hearing_preference';

  @override
  AppSettings build() {
    final preferences = ref.read(sharedPreferencesProvider);
    const defaults = AppSettings();
    final storedHearingPreference = preferences.getString(_hearingPreferenceKey);
    return AppSettings(
      speechRate: preferences.getDouble(_speechRateKey) ?? defaults.speechRate,
      language: AppLanguage.fromLocaleTag(preferences.getString(_languageKey)),
      saveMemories: preferences.getBool(_saveMemoriesKey) ?? defaults.saveMemories,
      handsFree: preferences.getBool(_handsFreeKey) ?? defaults.handsFree,
      hearingPreference: HearingPreference.values.asNameMap()[storedHearingPreference] ?? defaults.hearingPreference,
    );
  }

  /// Aplica [change] a las preferencias actuales y las guarda.
  Future<void> update(AppSettings Function(AppSettings current) change) async {
    state = change(state);
    final preferences = ref.read(sharedPreferencesProvider);
    await preferences.setDouble(_speechRateKey, state.speechRate);
    await preferences.setString(_languageKey, state.language.localeTag);
    await preferences.setBool(_saveMemoriesKey, state.saveMemories);
    await preferences.setBool(_handsFreeKey, state.handsFree);
    await preferences.setString(_hearingPreferenceKey, state.hearingPreference.name);
  }
}

/// Preferencias de la app.
final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

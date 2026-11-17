import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Cómo llega la pregunta del niño al modelo.
enum HearingMode {
  /// El audio WAV va directo a Gemma (lo preferido).
  direct,

  /// Respaldo: speech_to_text transcribe y se envía texto.
  transcribe,
}

class Settings {
  const Settings({
    this.speechRate = 0.45,
    this.lang = 'es-ES',
    this.saveMemories = false,
    this.handsFree = true,
    this.hearing = HearingMode.direct,
  });

  final double speechRate;
  final String lang;
  final bool saveMemories;
  final bool handsFree; // escuchar "saca la foto" sin tocar nada
  final HearingMode hearing;

  Settings copyWith({
    double? speechRate,
    String? lang,
    bool? saveMemories,
    bool? handsFree,
    HearingMode? hearing,
  }) =>
      Settings(
        speechRate: speechRate ?? this.speechRate,
        lang: lang ?? this.lang,
        saveMemories: saveMemories ?? this.saveMemories,
        handsFree: handsFree ?? this.handsFree,
        hearing: hearing ?? this.hearing,
      );
}

class SettingsController extends Notifier<Settings> {
  @override
  Settings build() {
    final p = ref.read(sharedPrefsProvider);
    return Settings(
      speechRate: p.getDouble('speechRate') ?? 0.45,
      lang: p.getString('lang') ?? 'es-ES',
      saveMemories: p.getBool('saveMemories') ?? false,
      handsFree: p.getBool('handsFree') ?? true,
      hearing: HearingMode.values.byName(p.getString('hearing') ?? HearingMode.direct.name),
    );
  }

  void _persist() {
    final p = ref.read(sharedPrefsProvider);
    p.setDouble('speechRate', state.speechRate);
    p.setString('lang', state.lang);
    p.setBool('saveMemories', state.saveMemories);
    p.setBool('handsFree', state.handsFree);
    p.setString('hearing', state.hearing.name);
  }

  void update(Settings Function(Settings s) change) {
    state = change(state);
    _persist();
  }
}

final settingsProvider = NotifierProvider<SettingsController, Settings>(SettingsController.new);

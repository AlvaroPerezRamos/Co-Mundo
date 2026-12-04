// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Filtra, ordena y elige las voces sin conexión que devuelve `flutter_tts`.

/// Filtra, ordena y elige las voces sin conexión que devuelve `flutter_tts`.
///
/// Está separado de `FlutterTtsSpeechSynthesizer` para poder probarlo sin el
/// plugin: solo trabaja con los mapas que devuelve `getVoices`.
library;

import '../../domain/models/voice_option.dart';

/// Catálogo de voces locales de un idioma.
abstract final class LocalVoiceCatalog {
  /// Convierte la lista cruda de `getVoices` en las voces sin conexión del
  /// idioma de [localeTag], de mejor a peor.
  ///
  /// Descarta las que necesitan red y las que no están descargadas. Incluye
  /// otras regiones del mismo idioma (por ejemplo, `es-US` para `es-ES`),
  /// pero detrás de las de la región exacta. Dentro de cada grupo ordena por
  /// calidad, después por latencia y por último por nombre, para que el orden
  /// sea siempre el mismo y «Voz 1» no cambie entre aperturas.
  static List<VoiceOption> offlineVoicesFor(List<dynamic> engineVoices, String localeTag) {
    final wantedLocale = _normalizedLocale(localeTag);
    final wantedLanguage = wantedLocale.split('-').first;
    final voicesByName = <String, VoiceOption>{};
    for (final engineVoice in engineVoices.whereType<Map<dynamic, dynamic>>()) {
      final engineLocale = '${engineVoice['locale']}';
      final voiceLocale = _normalizedLocale(engineLocale);
      final needsNetwork = '${engineVoice['network_required']}' == '1';
      final notInstalled = '${engineVoice['features']}'.contains('notInstalled');
      if (voiceLocale.split('-').first != wantedLanguage || needsNetwork || notInstalled) continue;
      final voiceName = '${engineVoice['name']}';
      voicesByName[voiceName] = VoiceOption(
        name: voiceName,
        // Tal cual la da el motor: `setVoice` la compara con la suya.
        localeTag: engineLocale,
        qualityRank: _qualityRank('${engineVoice['quality']}'),
        latencyRank: _latencyRank('${engineVoice['latency']}'),
      );
    }
    int regionRank(VoiceOption voice) => _normalizedLocale(voice.localeTag) == wantedLocale ? 1 : 0;
    return voicesByName.values.toList()..sort(
      (first, second) => [
        regionRank(second).compareTo(regionRank(first)),
        second.qualityRank.compareTo(first.qualityRank),
        second.latencyRank.compareTo(first.latencyRank),
        first.name.compareTo(second.name),
      ].firstWhere((comparison) => comparison != 0, orElse: () => 0),
    );
  }

  /// Elige la voz que se va a usar: la que indicó el adulto ([preferredName])
  /// si sigue instalada, o la mejor de [offlineVoices] en caso contrario.
  ///
  /// Devuelve `null` si no hay ninguna voz local; entonces el motor usa la
  /// suya por defecto.
  static VoiceOption? choose(List<VoiceOption> offlineVoices, {String? preferredName}) {
    for (final voice in offlineVoices) {
      if (voice.name == preferredName) return voice;
    }
    return offlineVoices.isEmpty ? null : offlineVoices.first;
  }

  /// `es_ES`, `ES-es` → `es-es`.
  static String _normalizedLocale(String locale) => locale.toLowerCase().replaceAll('_', '-');

  /// Android da la calidad como texto o como número; iOS, como texto.
  static int _qualityRank(String quality) => switch (quality) {
    'very high' || '500' || 'premium' => 4,
    'high' || '400' || 'enhanced' => 3,
    'normal' || '300' || 'default' => 2,
    _ => 1,
  };

  static int _latencyRank(String latency) => switch (latency) {
    'very low' => 3,
    'low' => 2,
    'normal' => 1,
    _ => 0,
  };
}

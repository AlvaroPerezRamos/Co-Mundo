// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Tests del filtrado, orden y elección de las voces sin conexión.

import 'package:co_mundo/domain/models/voice_option.dart';
import 'package:co_mundo/infrastructure/speech/local_voice_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

/// Crea un mapa como los que devuelve `getVoices` en Android.
Map<String, String> engineVoice(
  String name,
  String locale, {
  String quality = 'normal',
  String latency = 'normal',
  bool networkRequired = false,
  String features = '',
}) => {
  'name': name,
  'locale': locale,
  'quality': quality,
  'latency': latency,
  'network_required': networkRequired ? '1' : '0',
  'features': features,
};

void main() {
  final engineVoices = <dynamic>[
    engineVoice('es-us-x-sfb-local', 'es-US', quality: 'very high'),
    engineVoice('es-es-x-eea-local', 'es-ES'),
    engineVoice('es-es-x-eed-local', 'es-ES', quality: 'high'),
    engineVoice('es-es-x-eea-network', 'es-ES', quality: 'very high', networkRequired: true),
    engineVoice('es-es-x-eef-local', 'es-ES', quality: 'very high', features: 'notInstalled'),
    engineVoice('en-us-x-sfg-local', 'en-US', quality: 'very high'),
    'no es un mapa',
  ];

  group('offlineVoicesFor', () {
    test('descarta las voces de red, las no instaladas y las de otro idioma', () {
      final voiceNames = LocalVoiceCatalog.offlineVoicesFor(engineVoices, 'es-ES').map((voice) => voice.name);
      expect(voiceNames, isNot(contains('es-es-x-eea-network')));
      expect(voiceNames, isNot(contains('es-es-x-eef-local')));
      expect(voiceNames, isNot(contains('en-us-x-sfg-local')));
    });

    test('pone primero la región exacta y, dentro de ella, la mejor calidad', () {
      final voiceNames = LocalVoiceCatalog.offlineVoicesFor(engineVoices, 'es-ES').map((voice) => voice.name);
      expect(voiceNames, ['es-es-x-eed-local', 'es-es-x-eea-local', 'es-us-x-sfb-local']);
    });

    test('reconoce la región exacta aunque venga con guion bajo y la conserva tal cual', () {
      final voices = LocalVoiceCatalog.offlineVoicesFor([
        engineVoice('es-us-x-sfb-local', 'es-US', quality: 'very high'),
        engineVoice('es-es-x-eea-local', 'es_ES'),
      ], 'es-ES');
      expect(voices.first.name, 'es-es-x-eea-local');
      expect(voices.first.localeTag, 'es_ES');
    });

    test('el orden es estable aunque el motor devuelva las voces en otro orden', () {
      final reversedVoices = engineVoices.reversed.toList();
      expect(
        LocalVoiceCatalog.offlineVoicesFor(reversedVoices, 'es-ES'),
        LocalVoiceCatalog.offlineVoicesFor(engineVoices, 'es-ES'),
      );
    });

    test('marca como alta calidad las voces «high» y «very high»', () {
      final voices = LocalVoiceCatalog.offlineVoicesFor(engineVoices, 'es-ES');
      expect(voices.map((voice) => voice.isHighQuality), [true, false, true]);
    });
  });

  group('choose', () {
    final offlineVoices = LocalVoiceCatalog.offlineVoicesFor(engineVoices, 'es-ES');

    test('usa la voz elegida por el adulto si sigue instalada', () {
      expect(LocalVoiceCatalog.choose(offlineVoices, preferredName: 'es-us-x-sfb-local')?.name, 'es-us-x-sfb-local');
    });

    test('si la voz elegida ya no está, usa la mejor', () {
      expect(LocalVoiceCatalog.choose(offlineVoices, preferredName: 'desinstalada')?.name, 'es-es-x-eed-local');
    });

    test('sin preferencia usa la mejor', () {
      expect(LocalVoiceCatalog.choose(offlineVoices)?.name, 'es-es-x-eed-local');
    });

    test('sin voces locales devuelve null', () {
      expect(LocalVoiceCatalog.choose(const <VoiceOption>[]), isNull);
    });
  });
}

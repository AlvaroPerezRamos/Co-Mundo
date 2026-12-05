// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tests de las preferencias del adulto y su persistencia entre sesiones.

import 'package:co_mundo/domain/models/buddy_look.dart';
import 'package:co_mundo/domain/models/child_age.dart';
import 'package:co_mundo/state/providers.dart';
import 'package:co_mundo/state/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;

  ProviderContainer createContainer() =>
      ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(preferences)]);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  test('en la primera ejecución falta la edad y el tutorial está pendiente', () {
    final container = createContainer();
    addTearDown(container.dispose);
    final settings = container.read(settingsProvider);
    expect(settings.childAge, isNull);
    expect(settings.effectiveChildAge, ChildAge.assumed);
    expect(settings.tutorialCompleted, isFalse);
  });

  test('la edad y el tutorial completado se guardan entre sesiones', () async {
    final firstSession = createContainer();
    await firstSession
        .read(settingsProvider.notifier)
        .update((current) => current.copyWith(childAge: 4, tutorialCompleted: true));
    firstSession.dispose();

    final secondSession = createContainer();
    addTearDown(secondSession.dispose);
    final settings = secondSession.read(settingsProvider);
    expect(settings.childAge, 4);
    expect(settings.tutorialCompleted, isTrue);
  });

  test('la voz elegida se guarda entre sesiones y se puede volver a la automática', () async {
    final firstSession = createContainer();
    await firstSession
        .read(settingsProvider.notifier)
        .update((current) => current.copyWith(voiceName: () => 'es-es-x-eed-local'));
    firstSession.dispose();

    final secondSession = createContainer();
    expect(secondSession.read(settingsProvider).voiceName, 'es-es-x-eed-local');
    await secondSession.read(settingsProvider.notifier).update((current) => current.copyWith(voiceName: () => null));
    secondSession.dispose();

    final thirdSession = createContainer();
    addTearDown(thirdSession.dispose);
    expect(thirdSession.read(settingsProvider).voiceName, isNull);
    expect(preferences.containsKey('co_mundo.voice_name'), isFalse);
  });

  test('copyWith sin voiceName conserva la voz elegida', () {
    const settings = AppSettings(voiceName: 'es-es-x-eed-local');
    expect(settings.copyWith(speechRate: 0.6).voiceName, 'es-es-x-eed-local');
  });

  test('el aspecto del personaje se guarda entre sesiones', () async {
    const chosenLook = BuddyLook(
      background: SceneBackground.night,
      color: BuddyColor.lavender,
      antennaTip: AntennaTip.star,
    );
    final firstSession = createContainer();
    await firstSession.read(settingsProvider.notifier).update((current) => current.copyWith(buddyLook: chosenLook));
    firstSession.dispose();

    final secondSession = createContainer();
    addTearDown(secondSession.dispose);
    expect(secondSession.read(settingsProvider).buddyLook, chosenLook);
  });

  test('un aspecto guardado con nombres desconocidos vuelve al de por defecto', () async {
    SharedPreferences.setMockInitialValues({
      'co_mundo.look.background': 'volcán',
      'co_mundo.look.color': 'arcoíris',
      'co_mundo.look.antenna_tip': 'cohete',
    });
    preferences = await SharedPreferences.getInstance();
    final container = createContainer();
    addTearDown(container.dispose);
    expect(container.read(settingsProvider).buddyLook, const BuddyLook());
  });

  test('una edad guardada fuera de rango se ajusta al cargarla', () async {
    SharedPreferences.setMockInitialValues({'co_mundo.child_age': 40});
    preferences = await SharedPreferences.getInstance();
    final container = createContainer();
    addTearDown(container.dispose);
    expect(container.read(settingsProvider).childAge, ChildAge.maximum);
  });
}

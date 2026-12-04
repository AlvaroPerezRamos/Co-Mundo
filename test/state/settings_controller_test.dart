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

  test('una edad guardada fuera de rango se ajusta al cargarla', () async {
    SharedPreferences.setMockInitialValues({'co_mundo.child_age': 40});
    preferences = await SharedPreferences.getInstance();
    final container = createContainer();
    addTearDown(container.dispose);
    expect(container.read(settingsProvider).childAge, ChildAge.maximum);
  });
}

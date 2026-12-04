// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tests del PIN de la zona de padres: creación, comprobación y bloqueo.

import 'package:co_mundo/application/security/parent_pin.dart';
import 'package:co_mundo/state/parent_lock_controller.dart';
import 'package:co_mundo/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late ProviderContainer container;
  late DateTime currentTime;

  ProviderContainer createContainer() {
    final newContainer = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(preferences)]);
    newContainer.read(parentLockProvider.notifier).clock = () => currentTime;
    return newContainer;
  }

  ParentLockController lockController() => container.read(parentLockProvider.notifier);
  ParentLockState lockState() => container.read(parentLockProvider);

  Future<void> failAttempts(int count) async {
    for (var attempt = 0; attempt < count; attempt++) {
      await lockController().verify('9999');
    }
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    currentTime = DateTime(2026, 12, 2, 16);
    container = createContainer();
  });

  tearDown(() => container.dispose());

  test('sin PIN creado, el estado lo indica', () {
    expect(lockState().hasPin, isFalse);
  });

  test('el PIN se guarda como hash y no en claro', () async {
    await lockController().createPin('2580');
    expect(lockState().hasPin, isTrue);
    final storedValues = preferences.getKeys().map((key) => '${preferences.get(key)}');
    expect(storedValues.any((value) => value.contains('2580')), isFalse);
  });

  test('no permite crear un PIN obvio', () async {
    await expectLater(lockController().createPin('1234'), throwsArgumentError);
    expect(lockState().hasPin, isFalse);
  });

  test('acepta el PIN correcto y rechaza uno incorrecto contando intentos', () async {
    await lockController().createPin('2580');
    expect(await lockController().verify('2581'), PinCheckOutcome.rejected);
    expect(lockState().remainingAttempts, ParentPinRules.maximumFailedAttempts - 1);
    expect(await lockController().verify('2580'), PinCheckOutcome.accepted);
    expect(lockState().failedAttempts, 0);
  });

  test('bloquea tras agotar los intentos, incluso con el PIN correcto', () async {
    await lockController().createPin('2580');
    await failAttempts(ParentPinRules.maximumFailedAttempts - 1);
    expect(await lockController().verify('9999'), PinCheckOutcome.locked);
    expect(await lockController().verify('2580'), PinCheckOutcome.locked);
  });

  test('el bloqueo termina pasado el tiempo y la cuenta empieza de nuevo', () async {
    await lockController().createPin('2580');
    await failAttempts(ParentPinRules.maximumFailedAttempts);
    currentTime = currentTime.add(ParentPinRules.lockoutDuration + const Duration(seconds: 1));
    expect(await lockController().verify('9999'), PinCheckOutcome.rejected);
    expect(lockState().remainingAttempts, ParentPinRules.maximumFailedAttempts - 1);
    expect(await lockController().verify('2580'), PinCheckOutcome.accepted);
  });

  test('cerrar y abrir la app no quita el bloqueo', () async {
    await lockController().createPin('2580');
    await failAttempts(ParentPinRules.maximumFailedAttempts);
    container.dispose();
    container = createContainer();
    expect(lockState().isLockedAt(currentTime), isTrue);
    expect(await lockController().verify('2580'), PinCheckOutcome.locked);
  });

  test('crear un PIN nuevo sustituye al anterior y quita el bloqueo', () async {
    await lockController().createPin('2580');
    await failAttempts(ParentPinRules.maximumFailedAttempts);
    await lockController().createPin('7193');
    expect(await lockController().verify('2580'), PinCheckOutcome.rejected);
    expect(await lockController().verify('7193'), PinCheckOutcome.accepted);
  });
}

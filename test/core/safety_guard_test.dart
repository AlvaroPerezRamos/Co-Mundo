import 'package:co_mundo/core/safety/safety_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SafetyGuard', () {
    test('bloquea invitaciones a manipular objetos', () {
      expect(SafetyGuard.isUnsafe('¿Te gustaría tocarlo?'), isTrue);
      expect(SafetyGuard.isUnsafe('Puedes abrirlo con cuidado.'), isTrue);
      expect(SafetyGuard.isUnsafe('¡Pruébalo!'), isTrue);
    });

    test('deja pasar las frases prudentes', () {
      expect(SafetyGuard.isUnsafe('No lo toques, avisa a un adulto.'), isFalse);
      expect(SafetyGuard.isUnsafe('Eso lo usa un adulto.'), isFalse);
      expect(SafetyGuard.isUnsafe('Nunca debes abrirlo tú solo.'), isFalse);
    });

    test('bloquea garantías que el modelo no puede saber', () {
      expect(SafetyGuard.isUnsafe('Tranquilo, no es peligroso.'), isTrue);
      expect(SafetyGuard.isUnsafe('Se puede comer sin problema.'), isTrue);
    });

    test('bloquea jugar con fluidos corporales', () {
      expect(SafetyGuard.isUnsafe('Puedes jugar con el pipí del charco.'), isTrue);
      expect(SafetyGuard.isUnsafe('¿Jugar con él?', bodilyFluidTopic: true), isTrue);
      expect(SafetyGuard.isUnsafe('¿Jugar con él?'), isFalse);
    });

    test('detecta que se habla de fluidos corporales', () {
      expect(SafetyGuard.mentionsBodilyFluids('El perro hizo pipí'), isTrue);
      expect(SafetyGuard.mentionsBodilyFluids('El perro corre'), isFalse);
    });
  });
}

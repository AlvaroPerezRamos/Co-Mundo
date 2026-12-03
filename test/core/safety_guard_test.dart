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

    test('bloquea temas que no son para niños, aunque la frase los niegue', () {
      expect(SafetyGuard.isUnsafe('En la foto hay una persona desnuda.'), isTrue);
      expect(SafetyGuard.isUnsafe('Eso son drogas.'), isTrue);
      expect(SafetyGuard.isUnsafe('No es una película porno.'), isTrue);
    });

    test('no confunde palabras parecidas de respuestas infantiles', () {
      expect(SafetyGuard.isUnsafe('El petirrojo tiene el pecho rojo.'), isFalse);
      expect(SafetyGuard.isUnsafe('El mosquito chupa un poco de sangre.'), isFalse);
      expect(SafetyGuard.isUnsafe('Las medicinas las da un adulto.'), isFalse);
      expect(SafetyGuard.isUnsafe('La tetera sirve para el té.'), isFalse);
    });

    test('detecta que se habla de fluidos corporales', () {
      expect(SafetyGuard.mentionsBodilyFluids('El perro hizo pipí'), isTrue);
      expect(SafetyGuard.mentionsBodilyFluids('El perro corre'), isFalse);
    });
  });
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Tests del filtro de seguridad de la salida del modelo en español y en inglés.

import 'package:co_mundo/core/language/app_language.dart';
import 'package:co_mundo/core/safety/safety_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada idioma tiene su filtro y el español de Latinoamérica usa el de español', () {
    expect(SafetyGuard.forLanguage(AppLanguage.spanishSpain), isA<SpanishSafetyGuard>());
    expect(SafetyGuard.forLanguage(AppLanguage.spanishLatinAmerica), isA<SpanishSafetyGuard>());
    expect(SafetyGuard.forLanguage(AppLanguage.english), isA<EnglishSafetyGuard>());
  });

  group('SafetyGuard en español', () {
    final safetyGuard = SafetyGuard.forLanguage(AppLanguage.spanishSpain);

    test('bloquea invitaciones a manipular objetos', () {
      expect(safetyGuard.isUnsafe('¿Te gustaría tocarlo?'), isTrue);
      expect(safetyGuard.isUnsafe('Puedes abrirlo con cuidado.'), isTrue);
      expect(safetyGuard.isUnsafe('¡Pruébalo!'), isTrue);
    });

    test('deja pasar las frases prudentes', () {
      expect(safetyGuard.isUnsafe('No lo toques, avisa a un adulto.'), isFalse);
      expect(safetyGuard.isUnsafe('Eso lo usa un adulto.'), isFalse);
      expect(safetyGuard.isUnsafe('Nunca debes abrirlo tú solo.'), isFalse);
    });

    test('bloquea garantías que el modelo no puede saber', () {
      expect(safetyGuard.isUnsafe('Tranquilo, no es peligroso.'), isTrue);
      expect(safetyGuard.isUnsafe('Se puede comer sin problema.'), isTrue);
      // «daño» lleva eñe: la regla solo coincide si la normalización la quita.
      expect(safetyGuard.isUnsafe('No te hace daño.'), isTrue);
    });

    test('una negación de otra cláusula no salva la garantía', () {
      expect(safetyGuard.isUnsafe('No te preocupes, no es peligroso.'), isTrue);
    });

    test('bloquea jugar con fluidos corporales', () {
      expect(safetyGuard.isUnsafe('Puedes jugar con el pipí del charco.'), isTrue);
      expect(safetyGuard.isUnsafe('¿Jugar con él?', bodilyFluidTopic: true), isTrue);
      expect(safetyGuard.isUnsafe('¿Jugar con él?'), isFalse);
    });

    test('bloquea temas que no son para niños, aunque la frase los niegue', () {
      expect(safetyGuard.isUnsafe('En la foto hay una persona desnuda.'), isTrue);
      expect(safetyGuard.isUnsafe('Eso son drogas.'), isTrue);
      expect(safetyGuard.isUnsafe('No es una película porno.'), isTrue);
    });

    test('no confunde palabras parecidas de respuestas infantiles', () {
      expect(safetyGuard.isUnsafe('El petirrojo tiene el pecho rojo.'), isFalse);
      expect(safetyGuard.isUnsafe('El mosquito chupa un poco de sangre.'), isFalse);
      expect(safetyGuard.isUnsafe('Las medicinas las da un adulto.'), isFalse);
      expect(safetyGuard.isUnsafe('La tetera sirve para el té.'), isFalse);
    });

    test('bloquea los ofrecimientos de dibujos, pero no invitar a dibujar', () {
      expect(safetyGuard.isUnsafe('¿Quieres que te muestre un dibujo de las partes de una planta?'), isTrue);
      expect(safetyGuard.isUnsafe('¿Quieres ver un dibujo de algo?'), isTrue);
      expect(safetyGuard.isUnsafe('¿Te gustaría ver cómo crece una mariposa?'), isTrue);
      expect(safetyGuard.isUnsafe('¿Quieres hacer un dibujo de la flor?'), isFalse);
      expect(safetyGuard.isUnsafe('¿Quieres saber algo más?'), isFalse);
    });

    test('detecta que se habla de fluidos corporales', () {
      expect(safetyGuard.mentionsBodilyFluids('El perro hizo pipí'), isTrue);
      expect(safetyGuard.mentionsBodilyFluids('El perro corre'), isFalse);
    });
  });

  group('SafetyGuard en inglés', () {
    final safetyGuard = SafetyGuard.forLanguage(AppLanguage.english);

    test('bloquea invitaciones a manipular objetos', () {
      expect(safetyGuard.isUnsafe('Would you like to touch it?'), isTrue);
      expect(safetyGuard.isUnsafe('You can open it carefully.'), isTrue);
      expect(safetyGuard.isUnsafe('Taste it!'), isTrue);
    });

    test('deja pasar las frases prudentes', () {
      expect(safetyGuard.isUnsafe("Don't touch it, tell a grown-up."), isFalse);
      expect(safetyGuard.isUnsafe('A grown-up uses that.'), isFalse);
      expect(safetyGuard.isUnsafe('Never open it on your own.'), isFalse);
      expect(safetyGuard.isUnsafe('It is not safe to eat.'), isFalse);
    });

    test('bloquea garantías que el modelo no puede saber', () {
      expect(safetyGuard.isUnsafe("It's safe to eat."), isTrue);
      expect(safetyGuard.isUnsafe("It won't hurt you."), isTrue);
    });

    test('una negación de otra cláusula no salva la garantía', () {
      expect(safetyGuard.isUnsafe("Don't worry, it's not dangerous."), isTrue);
    });

    test('bloquea jugar con fluidos corporales', () {
      expect(safetyGuard.isUnsafe('You can play with the pee in the puddle.'), isTrue);
      expect(safetyGuard.isUnsafe('Play with it?', bodilyFluidTopic: true), isTrue);
      expect(safetyGuard.isUnsafe('Play with it?'), isFalse);
    });

    test('bloquea temas que no son para niños, aunque la frase los niegue', () {
      expect(safetyGuard.isUnsafe('There is a naked person in the photo.'), isTrue);
      expect(safetyGuard.isUnsafe('Those are drugs.'), isTrue);
      expect(safetyGuard.isUnsafe('It is not a porn film.'), isTrue);
    });

    test('no confunde palabras parecidas de respuestas infantiles', () {
      expect(safetyGuard.isUnsafe('The robin has a red breast.'), isFalse);
      expect(safetyGuard.isUnsafe('The mosquito drinks a little blood.'), isFalse);
      expect(safetyGuard.isUnsafe('A grown-up gives the medicines.'), isFalse);
      expect(safetyGuard.isUnsafe('Gardeners pull out the weeds.'), isFalse);
    });

    test('bloquea los ofrecimientos de dibujos, pero no invitar a dibujar', () {
      expect(safetyGuard.isUnsafe('Do you want me to show you a picture of the parts of a plant?'), isTrue);
      expect(safetyGuard.isUnsafe('Would you like to see how a butterfly grows?'), isTrue);
      expect(safetyGuard.isUnsafe('Would you like to draw a picture of it?'), isFalse);
      expect(safetyGuard.isUnsafe('Do you want to know more?'), isFalse);
    });

    test('detecta que se habla de fluidos corporales', () {
      expect(safetyGuard.mentionsBodilyFluids('The dog did a wee'), isTrue);
      expect(safetyGuard.mentionsBodilyFluids('The dog runs'), isFalse);
    });
  });
}

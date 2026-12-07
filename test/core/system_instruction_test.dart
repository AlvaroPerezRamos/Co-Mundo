// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tests de la instrucción de sistema y del nivel de vocabulario por edad.

import 'package:co_mundo/core/language/app_language.dart';
import 'package:co_mundo/core/language/system_instruction.dart';
import 'package:co_mundo/domain/models/child_age.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('nivel de vocabulario por edad', () {
    test('cada edad cae en su nivel y los límites están incluidos', () {
      expect(VocabularyLevel.forAge(3), VocabularyLevel.earlyYears);
      expect(VocabularyLevel.forAge(5), VocabularyLevel.earlyYears);
      expect(VocabularyLevel.forAge(6), VocabularyLevel.primary);
      expect(VocabularyLevel.forAge(8), VocabularyLevel.primary);
      expect(VocabularyLevel.forAge(9), VocabularyLevel.older);
      expect(VocabularyLevel.forAge(12), VocabularyLevel.older);
    });

    test('las edades guardadas fuera de rango se ajustan', () {
      expect(ChildAge.clamp(1), ChildAge.minimum);
      expect(ChildAge.clamp(40), ChildAge.maximum);
    });
  });

  group('instrucción de sistema', () {
    test('incluye la edad del niño', () {
      expect(SystemInstruction.build(language: AppLanguage.spanishSpain, childAge: 4), contains('niño de 4 años'));
      expect(SystemInstruction.build(language: AppLanguage.english, childAge: 10), contains('10-year-old'));
    });

    test('cambia la longitud permitida según el nivel', () {
      String spanishFor(int age) => SystemInstruction.build(language: AppLanguage.spanishSpain, childAge: age);
      expect(spanishFor(4), contains('tres frases muy cortas'));
      expect(spanishFor(7), contains('cuatro frases cortas'));
      expect(spanishFor(10), contains('cinco frases'));
    });

    test('mantiene las reglas comunes en todos los niveles', () {
      for (final age in ChildAge.selectable) {
        final instruction = SystemInstruction.build(language: AppLanguage.spanishLatinAmerica, childAge: age);
        expect(instruction, contains('español de Latinoamérica'));
        expect(instruction, contains('no uses apelativos cariñosos'));
      }
    });
  });

  test('en todos los idiomas dice qué contestar ante una foto que no es para niños', () {
    expect(
      SystemInstruction.build(language: AppLanguage.spanishSpain, childAge: ChildAge.assumed),
      contains(SystemInstruction.notForChildrenAnswerSpanish),
    );
    expect(
      SystemInstruction.build(language: AppLanguage.spanishLatinAmerica, childAge: ChildAge.assumed),
      contains(SystemInstruction.notForChildrenAnswerSpanish),
    );
    expect(
      SystemInstruction.build(language: AppLanguage.english, childAge: ChildAge.assumed),
      contains(SystemInstruction.notForChildrenAnswerEnglish),
    );
  });

  test('no ofrece dibujos fuera de sus temas y pide hablar de lo principal con su nombre concreto', () {
    final spanish = SystemInstruction.build(language: AppLanguage.spanishSpain, childAge: ChildAge.assumed);
    expect(spanish, contains('no ofrezcas dibujos'));
    expect(spanish, contains('habla de la principal'));
    expect(spanish, contains('tiburón y no pez'));
    final english = SystemInstruction.build(language: AppLanguage.english, childAge: ChildAge.assumed);
    expect(english, contains('do not offer pictures'));
    expect(english, contains('talk about the main one'));
    expect(english, contains('shark, not fish'));
  });

  test('pide enseñar el dibujo directamente, sin preguntar si quiere verlo', () {
    expect(
      SystemInstruction.build(language: AppLanguage.spanishSpain, childAge: 12),
      contains('no le preguntes si quiere verlo, enséñaselo'),
    );
    expect(
      SystemInstruction.build(language: AppLanguage.english, childAge: 12),
      contains('do not ask whether they want to see it, just show it'),
    );
  });

  test('en todos los idiomas pide abrir la cámara con take_photo cuando el niño pide una foto', () {
    for (final language in AppLanguage.values) {
      expect(
        SystemInstruction.build(language: language, childAge: ChildAge.assumed),
        contains('take_photo'),
        reason: language.localeTag,
      );
    }
  });

  test('en todos los idiomas recuerda los dibujos y la herramienta show_diagram', () {
    for (final language in AppLanguage.values) {
      expect(
        SystemInstruction.build(language: language, childAge: ChildAge.assumed),
        contains('show_diagram'),
        reason: language.localeTag,
      );
    }
  });
}

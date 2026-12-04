// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tests de las reglas del PIN de padres, su hash y el reto para recuperarlo.

import 'dart:math' as math;

import 'package:co_mundo/application/security/parent_pin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('reglas del PIN', () {
    test('solo acepta exactamente cuatro cifras', () {
      expect(ParentPinRules.hasValidFormat('2580'), isTrue);
      expect(ParentPinRules.hasValidFormat('258'), isFalse);
      expect(ParentPinRules.hasValidFormat('25801'), isFalse);
      expect(ParentPinRules.hasValidFormat('25a0'), isFalse);
    });

    test('rechaza cifras repetidas y escaleras', () {
      for (final obviousPin in ['0000', '7777', '1234', '6789', '9876', '3210']) {
        expect(ParentPinRules.isAcceptable(obviousPin), isFalse, reason: obviousPin);
      }
      for (final validPin in ['2580', '1235', '7193', '1122']) {
        expect(ParentPinRules.isAcceptable(validPin), isTrue, reason: validPin);
      }
    });
  });

  group('hash del PIN', () {
    test('el mismo PIN con la misma sal da el mismo hash y no contiene el PIN', () {
      final firstHash = ParentPinHasher.hash(pin: '2580', salt: 'sal');
      expect(ParentPinHasher.hash(pin: '2580', salt: 'sal'), firstHash);
      expect(firstHash, isNot(contains('2580')));
    });

    test('la sal cambia el hash', () {
      expect(ParentPinHasher.hash(pin: '2580', salt: 'sal-a'), isNot(ParentPinHasher.hash(pin: '2580', salt: 'sal-b')));
    });

    test('cada sal nueva es distinta', () {
      expect(ParentPinHasher.newSalt(), isNot(ParentPinHasher.newSalt()));
    });
  });

  group('reto para adultos', () {
    test('acepta el producto, con espacios alrededor, y rechaza lo demás', () {
      const challenge = AdultChallenge(leftFactor: 37, rightFactor: 48);
      expect(challenge.isSolvedBy('1776'), isTrue);
      expect(challenge.isSolvedBy(' 1776 '), isTrue);
      expect(challenge.isSolvedBy('1775'), isFalse);
      expect(challenge.isSolvedBy(''), isFalse);
    });

    test('los factores aleatorios tienen dos cifras y no son de las tablas del 1 al 12', () {
      final random = math.Random(42);
      for (var attempt = 0; attempt < 200; attempt++) {
        final challenge = AdultChallenge.random(random);
        expect(challenge.leftFactor, inInclusiveRange(13, 49));
        expect(challenge.rightFactor, inInclusiveRange(13, 49));
      }
    });
  });
}

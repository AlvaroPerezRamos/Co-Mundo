// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Tests del troceado de la respuesta en fragmentos para la voz y del filtro de seguridad.

import 'package:co_mundo/core/language/app_language.dart';
import 'package:co_mundo/core/safety/safety_guard.dart';
import 'package:co_mundo/core/text/answer_chunker.dart';
import 'package:flutter_test/flutter_test.dart';

/// Troceador con el filtro de español, el idioma de la mayoría de los casos.
AnswerChunker spanishChunker() => AnswerChunker(safetyGuard: SafetyGuard.forLanguage(AppLanguage.spanishSpain));

/// Pasa [answer] al troceador palabra a palabra, como haría el modelo.
List<String> chunkWordByWord(AnswerChunker chunker, String answer) => [
  for (final word in answer.split(' ')) ...chunker.add('$word '),
  ...chunker.close(),
];

void main() {
  group('AnswerChunker', () {
    test('entrega el primer fragmento antes de terminar la frase', () {
      final chunker = spanishChunker();
      final firstChunks = <String>[];
      for (final word in 'Es una farola muy alta que da luz por la noche en la calle'.split(' ')) {
        firstChunks.addAll(chunker.add('$word '));
        if (firstChunks.isNotEmpty) break;
      }
      expect(firstChunks, isNotEmpty);
      expect(firstChunks.first.split(' ').length, lessThanOrEqualTo(6));
    });

    test('corta por frases y conserva todo el texto seguro', () {
      final chunker = spanishChunker();
      final chunks = chunkWordByWord(chunker, 'Es un semáforo. Sirve para cruzar la calle.');
      expect(chunks.join(' '), 'Es un semáforo. Sirve para cruzar la calle.');
      expect(chunker.visibleText, 'Es un semáforo. Sirve para cruzar la calle.');
      expect(chunker.blockedSentences, isEmpty);
    });

    test('omite la frase insegura y deja pasar el resto', () {
      final chunker = spanishChunker();
      final chunks = chunkWordByWord(chunker, 'Es un cuchillo. ¿Te gustaría tocarlo? Avisa a un adulto.');
      final spokenText = chunks.join(' ');
      expect(spokenText, isNot(contains('tocarlo')));
      expect(spokenText, contains('Avisa a un adulto.'));
      expect(chunker.blockedSentences, hasLength(1));
    });

    test('no dice la frase corrupta con letras de otro alfabeto', () {
      final chunker = spanishChunker();
      final chunks = chunkWordByWord(
        chunker,
        'Sirven para oír. Son como unos altav отлисos para tu oído. ¿Qué te gustaría escuchar?',
      );
      final spokenText = chunks.join(' ');
      expect(spokenText, isNot(contains('отлисos')));
      expect(spokenText, contains('Sirven para oír.'));
      expect(spokenText, contains('¿Qué te gustaría escuchar?'));
      expect(chunker.blockedSentences, hasLength(1));
    });

    test('en inglés usa el filtro de inglés', () {
      final chunker = AnswerChunker(safetyGuard: SafetyGuard.forLanguage(AppLanguage.english));
      final chunks = chunkWordByWord(chunker, 'It is a knife. Would you like to touch it? Tell a grown-up.');
      final spokenText = chunks.join(' ');
      expect(spokenText, isNot(contains('touch it')));
      expect(spokenText, contains('Tell a grown-up.'));
      expect(chunker.blockedSentences, hasLength(1));
    });

    test('las tildes, la eñe y los signos del español no cuentan como otro alfabeto', () {
      final chunker = spanishChunker();
      chunkWordByWord(chunker, '¡Qué pingüino tan pequeñín! ¿Lo ves?');
      expect(chunker.blockedSentences, isEmpty);
    });
  });
}

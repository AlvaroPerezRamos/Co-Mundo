import 'package:co_mundo/core/language/app_language.dart';
import 'package:co_mundo/core/language/character_phrases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('frase tras la foto', () {
    for (final language in AppLanguage.values) {
      final phrases = CharacterPhrases.forLanguage(language);

      test('${language.localeTag}: sin caras, invita a preguntar', () {
        expect(phrases.afterPhoto(hiddenFaces: 0), phrases.photoTaken);
      });

      test('${language.localeTag}: con caras pixeladas, recuerda pedir permiso', () {
        expect(phrases.afterPhoto(hiddenFaces: 1), phrases.photoTakenWithFacesHidden);
        expect(phrases.afterPhoto(hiddenFaces: 3), phrases.photoTakenWithFacesHidden);
        expect(phrases.photoTakenWithFacesHidden, isNot(phrases.photoTaken));
      });
    }
  });
}

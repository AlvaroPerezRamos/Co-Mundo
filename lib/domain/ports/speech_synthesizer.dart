/// Contrato de la voz del personaje.
library;

import 'package:flutter/foundation.dart';

/// Síntesis de voz del personaje.
///
/// Los fragmentos se encolan y se dicen en orden, sin silencios entre ellos.
abstract interface class SpeechSynthesizer {
  /// Descripción de la voz elegida (para el diagnóstico).
  String get description;

  /// `true` mientras suena la voz; anima la boca del personaje.
  ValueListenable<bool> get isSpeaking;

  /// Se incrementa con cada palabra pronunciada; da «bocados» a la boca.
  ValueListenable<int> get spokenWordCount;

  /// Prepara el motor con el idioma [localeTag] y la velocidad [speechRate].
  Future<void> initialize({required String localeTag, required double speechRate});

  /// Cambia el idioma o la velocidad en caliente.
  Future<void> configure({required String localeTag, required double speechRate});

  /// Llama a [onFirstSound] cuando empiece a sonar el siguiente fragmento.
  ///
  /// Sirve para medir cuánto tarda el niño en oír la respuesta.
  void notifyOnFirstSound(VoidCallback onFirstSound);

  /// Encola [text] tras lo que ya se esté diciendo.
  void enqueue(String text);

  /// Para lo que se esté diciendo, dice [text] y espera a que termine.
  Future<void> say(String text);

  /// Completa cuando termina todo lo encolado.
  Future<void> waitUntilFinished();

  /// Para la voz y vacía la cola.
  Future<void> stop();

  /// Libera los recursos del motor.
  Future<void> dispose();
}

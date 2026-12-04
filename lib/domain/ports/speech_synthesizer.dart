// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato de la voz del personaje.

/// Contrato de la voz del personaje.
library;

import 'package:flutter/foundation.dart';

import '../models/voice_option.dart';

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

  /// Voces sin conexión instaladas para el idioma de [localeTag], de mejor a peor.
  ///
  /// Puede estar vacía si el móvil no tiene ninguna descargada para ese idioma.
  Future<List<VoiceOption>> offlineVoices(String localeTag);

  /// Prepara el motor con el idioma [localeTag], la velocidad [speechRate] y,
  /// si el adulto eligió una, la voz [voiceName].
  ///
  /// Si [voiceName] es `null` o ya no está instalada se usa la mejor voz local.
  Future<void> initialize({required String localeTag, required double speechRate, String? voiceName});

  /// Cambia el idioma, la velocidad o la voz en caliente.
  Future<void> configure({required String localeTag, required double speechRate, String? voiceName});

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

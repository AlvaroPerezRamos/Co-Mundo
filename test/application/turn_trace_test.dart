// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Tests de la línea de log de cada turno, usada para recoger las pruebas en el móvil.

import 'dart:convert';

import 'package:co_mundo/application/diagnostics/turn_trace.dart';
import 'package:co_mundo/application/listening/hearing_strategy.dart';
import 'package:co_mundo/domain/models/engine_settings.dart';
import 'package:flutter_test/flutter_test.dart';

/// Quita el prefijo de [logLine] y devuelve el JSON como mapa.
Map<String, dynamic> decodeLogLine(String logLine) {
  expect(logLine, startsWith('${TurnTrace.logLinePrefix} '));
  return jsonDecode(logLine.substring(TurnTrace.logLinePrefix.length + 1)) as Map<String, dynamic>;
}

void main() {
  test('la línea de log es una sola línea con el prefijo y los datos del turno', () {
    final trace = TurnTrace(kind: TurnKind.voice, hearingMethod: HearingMethod.audioToModel)
      ..engine = const EngineSettings()
      ..transcript = '¿Por qué\nvuela?'
      ..firstTokenMilliseconds = 5300
      ..totalMilliseconds = 17800
      ..spokenAnswer = 'Vuela porque mueve las alas.'
      ..outcome = TurnOutcome.correct;

    final logLine = trace.toLogLine();
    expect(logLine, isNot(contains('\n')), reason: 'los saltos de línea van escapados en el JSON');

    final turnData = decodeLogLine(logLine);
    expect(turnData['kind'], 'voice');
    expect(turnData['hearingMethod'], 'audioToModel');
    expect(turnData['engine'], 'CPU');
    expect(turnData['outcome'], 'correct');
    expect(turnData['firstTokenMs'], 5300);
    expect(turnData['totalMs'], 17800);
    expect(turnData['transcript'], '¿Por qué\nvuela?');
    expect(turnData['spokenAnswer'], 'Vuela porque mueve las alas.');
  });

  test('la instrucción larga se corta para no superar el límite de logcat', () {
    final trace = TurnTrace(kind: TurnKind.typed)..prompt = 'a' * (TurnTrace.maximumLoggedPromptLength + 500);
    final loggedPrompt = decodeLogLine(trace.toLogLine())['prompt'] as String;
    expect(loggedPrompt.length, TurnTrace.maximumLoggedPromptLength + 1);
    expect(loggedPrompt, endsWith('…'));
  });
}

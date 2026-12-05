// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Tests de las líneas de log de cada turno, usadas para recoger las pruebas en el móvil.

import 'package:co_mundo/application/diagnostics/turn_log.dart';
import 'package:co_mundo/application/diagnostics/turn_trace.dart';
import 'package:co_mundo/application/listening/hearing_strategy.dart';
import 'package:co_mundo/domain/models/engine_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el turno se escribe con todos sus datos, el idioma y la edad, y se vuelve a leer igual', () {
    final trace = TurnTrace(kind: TurnKind.voice, hearingMethod: HearingMethod.audioToModel)
      ..engine = const EngineSettings()
      ..languageTag = 'es-ES'
      ..childAge = 4
      ..transcript = '¿Por qué\nvuela?'
      ..firstTokenMilliseconds = 5300
      ..totalMilliseconds = 17800
      ..spokenAnswer = 'Vuela porque mueve las alas.'
      ..outcome = TurnOutcome.correct;

    final logLines = trace.toLogLines();
    expect(logLines, everyElement(startsWith('${TurnLog.linePrefix} ')));
    expect(logLines, everyElement(isNot(contains('\n'))), reason: 'cada línea es una sola línea');

    final turnData = TurnLog.decode(logLines.join('\n')).single;
    expect(turnData['kind'], 'voice');
    expect(turnData['language'], 'es-ES');
    expect(turnData['childAge'], 4);
    expect(turnData['hearingMethod'], 'audioToModel');
    expect(turnData['engine'], 'CPU');
    expect(turnData['outcome'], 'correct');
    expect(turnData['firstTokenMs'], 5300);
    expect(turnData['totalMs'], 17800);
    expect(turnData['transcript'], '¿Por qué\nvuela?');
    expect(turnData['spokenAnswer'], 'Vuela porque mueve las alas.');
  });

  test('la instrucción larga se recorta', () {
    final trace = TurnTrace(kind: TurnKind.typed)..prompt = 'a' * (TurnTrace.maximumLoggedPromptLength + 500);
    final loggedPrompt = TurnLog.decode(trace.toLogLines().join('\n')).single['prompt'] as String;
    expect(loggedPrompt.length, TurnTrace.maximumLoggedPromptLength + 1);
    expect(loggedPrompt, endsWith('…'));
  });
}

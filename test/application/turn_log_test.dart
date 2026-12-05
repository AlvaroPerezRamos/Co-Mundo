// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-05
// Versión: 1.0.0
// Descripción: Tests del formato de log de los turnos: trozos cortos, solo ASCII y lectura posterior.

import 'package:co_mundo/application/diagnostics/turn_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Respuesta larga como las de 9 a 12 años, con tildes, eñes, comillas y un emoji.
  final longAnswer = List.filled(
    20,
    '¡Es una pregunta muy interesante! La lluvia ocurre porque el agua se calienta, sube a la atmósfera '
    'y se enfría: «así se forman las nubes» 🌧️.',
  ).join(' ');
  final turnData = <String, Object?>{'startedAt': '2026-12-05T01:44:41', 'childAge': 10, 'spokenAnswer': longAnswer};

  test('un turno largo se parte en líneas cortas, solo ASCII, que se vuelven a juntar igual', () {
    final logLines = TurnLog.encode(turnData, turnId: '42');
    expect(logLines.length, greaterThan(1));
    for (final line in logLines) {
      expect(line.length, lessThanOrEqualTo(TurnLog.maximumChunkLength + 40));
      expect(line.codeUnits.every((codeUnit) => codeUnit < 0x80), isTrue, reason: 'solo ASCII');
      expect(line, isNot(endsWith(' ')), reason: 'algunas consolas quitan los espacios finales');
    }
    expect(TurnLog.decode(logLines.join('\n')).single, turnData);
  });

  test('se leen aunque haya otras líneas en medio, prefijos de logcat y saltos de línea de Windows', () {
    final firstTurn = TurnLog.encode(turnData, turnId: '1');
    final secondTurn = TurnLog.encode({'startedAt': 'b', 'spokenAnswer': 'Corta.'}, turnId: '2');
    final logText = [
      'Launching lib/main.dart on V2337 in profile mode...',
      for (final line in firstTurn) ...['I/flutter ( 7378): $line\r', 'W/binder: avc: denied { ioctl }'],
      'I/flutter ( 7378): ${secondTurn.single}',
    ].join('\n');

    final turns = TurnLog.decode(logText);
    expect(turns, hasLength(2));
    expect(turns.first, turnData);
    expect(turns.last['spokenAnswer'], 'Corta.');
  });

  test('descarta un turno al que le falta un trozo', () {
    final logLines = TurnLog.encode(turnData, turnId: '7')..removeAt(1);
    expect(TurnLog.decode(logLines.join('\n')), isEmpty);
  });
}

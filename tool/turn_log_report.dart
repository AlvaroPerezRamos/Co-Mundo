// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-05
// Versión: 1.0.0
// Descripción: Convierte los turnos de un log de `flutter run` en una tabla CSV.

/// Convierte los turnos de un log de `flutter run` en una tabla CSV.
///
/// Uso:
///
/// ```sh
/// dart run tool/turn_log_report.dart log_voz.txt [turnos.csv]
/// ```
///
/// Lee las líneas `CO_MUNDO_TURN` ([TurnLog]) y escribe una fila por turno en
/// el CSV indicado (por defecto, el nombre del log con `.csv`). El CSV va en
/// UTF-8 con BOM y separado por `;`, para que Excel en español lo abra bien.
/// El log puede estar en UTF-8 o en UTF-16, que es como lo guarda
/// `Tee-Object` de PowerShell 5.
library;

import 'dart:convert';
import 'dart:io';

import 'package:co_mundo/application/diagnostics/turn_log.dart';

/// Columnas del CSV: título y clave del JSON del turno.
///
/// Los tiempos se pasan de milisegundos a segundos.
const List<(String, String)> columns = [
  ('Hora', 'startedAt'),
  ('Tipo', 'kind'),
  ('Idioma', 'language'),
  ('Edad', 'childAge'),
  ('Cómo se oyó', 'hearingMethod'),
  ('Motor', 'engine'),
  ('Resultado', 'outcome'),
  ('Reacción (s)', 'reactionMs'),
  ('Texto listo (s)', 'transcriptMs'),
  ('Espera a la foto (s)', 'photoWaitMs'),
  ('Primer token (s)', 'firstTokenMs'),
  ('Primera palabra (s)', 'firstWordMs'),
  ('Total (s)', 'totalMs'),
  ('Foto enviada', 'imageSent'),
  ('Conversación nueva', 'newConversation'),
  ('Caras ocultas', 'facesHidden'),
  ('Diagrama', 'diagram'),
  ('Lo que se oyó', 'transcript'),
  ('Lo que se dijo', 'spokenAnswer'),
  ('Frases bloqueadas', 'blockedSentences'),
];

/// Lee [logFile] en UTF-16 (con o sin BOM) o en UTF-8.
String readLog(File logFile) {
  final bytes = logFile.readAsBytesSync();
  final looksUtf16 =
      (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) || (bytes.length >= 2 && bytes[1] == 0x00);
  if (!looksUtf16) return utf8.decode(bytes, allowMalformed: true);
  final codeUnits = <int>[
    for (var index = bytes[0] == 0xFF ? 2 : 0; index + 1 < bytes.length; index += 2)
      bytes[index] | (bytes[index + 1] << 8),
  ];
  return String.fromCharCodes(codeUnits);
}

/// Valor de la celda de [key] para [turnData], ya formateado.
String cellValue(Map<String, dynamic> turnData, String key) {
  final value = turnData[key];
  if (value == null) return '';
  if (key.endsWith('Ms') && value is num) return (value / 1000).toStringAsFixed(2).replaceAll('.', ',');
  if (key == 'startedAt' && value is String && value.length >= 19) return value.substring(11, 19);
  if (value is List) return value.join(' | ');
  return '$value';
}

/// Celda CSV: entre comillas si contiene el separador, comillas o saltos de línea.
String csvCell(String value) => value.contains(RegExp('[;"\n\r]')) ? '"${value.replaceAll('"', '""')}"' : value;

void main(List<String> arguments) {
  if (arguments.isEmpty) {
    stderr.writeln('Uso: dart run tool/turn_log_report.dart <log> [salida.csv]');
    exitCode = 64;
    return;
  }
  final logFile = File(arguments.first);
  if (!logFile.existsSync()) {
    stderr.writeln('No existe ${logFile.path}');
    exitCode = 66;
    return;
  }
  final turns = TurnLog.decode(readLog(logFile));
  final outputPath = arguments.length > 1 ? arguments[1] : '${logFile.path.replaceAll(RegExp(r'\.[^.\\/]*$'), '')}.csv';
  final csv = StringBuffer('﻿')..writeln(columns.map((column) => csvCell(column.$1)).join(';'));
  for (final turnData in turns) {
    csv.writeln(columns.map((column) => csvCell(cellValue(turnData, column.$2))).join(';'));
  }
  File(outputPath).writeAsStringSync(csv.toString());
  stdout.writeln('${turns.length} turnos escritos en $outputPath');
}

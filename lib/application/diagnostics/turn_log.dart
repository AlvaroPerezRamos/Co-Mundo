// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-05
// Versión: 1.0.0
// Descripción: Formato de las líneas de log de cada turno y su lectura posterior.

/// Formato de las líneas de log de cada turno y su lectura posterior.
///
/// Solo usa `dart:convert`, sin Flutter, para que también lo pueda usar
/// `tool/turn_log_report.dart` con `dart run`.
library;

import 'dart:convert';

/// Escribe y lee los turnos en el log de `flutter run`.
///
/// Cada turno es un JSON que se escribe en una o varias líneas con este formato:
///
/// ```text
/// CO_MUNDO_TURN <id> <parte>/<total> <trozo del JSON>
/// ```
///
/// Dos decisiones salen de la prueba por edades en el móvil:
/// - **Trozos cortos.** Logcat corta las líneas de unos 1000 bytes, y las
///   respuestas largas (9 a 12 años) llegaban con el JSON incompleto.
/// - **Solo ASCII.** Los caracteres no ASCII van como `\uXXXX`. La consola
///   de PowerShell leía mal el UTF-8 («┬┐Por qu├®») y algunos caracteres
///   rompían el JSON; así el log se lee igual con cualquier codificación.
abstract final class TurnLog {
  /// Prefijo de las líneas de log de los turnos.
  static const String linePrefix = 'CO_MUNDO_TURN';

  /// Longitud máxima del trozo de JSON de cada línea, en caracteres (ASCII).
  ///
  /// Con el prefijo, el id y lo que añade logcat queda muy por debajo del límite.
  static const int maximumChunkLength = 700;

  /// Línea de un trozo: id, número de parte, total y trozo.
  static final RegExp _chunkLine = RegExp(r'CO_MUNDO_TURN (\d+) (\d+)/(\d+) (.*)$');

  /// Convierte [turnData] en las líneas de log del turno [turnId].
  ///
  /// Ningún trozo termina en espacio: algunas consolas quitan los espacios del
  /// final de línea y se perderían al volver a juntar los trozos.
  static List<String> encode(Map<String, Object?> turnData, {required String turnId}) {
    final asciiJson = _asciiOnly(jsonEncode(turnData));
    final chunks = <String>[];
    var chunkStart = 0;
    while (chunkStart < asciiJson.length) {
      var chunkEnd = (chunkStart + maximumChunkLength).clamp(0, asciiJson.length);
      while (chunkEnd < asciiJson.length && chunkEnd > chunkStart + 1 && asciiJson[chunkEnd - 1] == ' ') {
        chunkEnd--;
      }
      chunks.add(asciiJson.substring(chunkStart, chunkEnd));
      chunkStart = chunkEnd;
    }
    return [for (final (index, chunk) in chunks.indexed) '$linePrefix $turnId ${index + 1}/${chunks.length} $chunk'];
  }

  /// Lee todos los turnos completos de [logText], en el orden en que empezaron.
  ///
  /// Ignora el resto de líneas del log, aunque se intercalen con los trozos,
  /// y los turnos a los que les falta algún trozo o que no son JSON válido.
  static List<Map<String, dynamic>> decode(String logText) {
    final chunksByTurn = <String, Map<int, String>>{};
    final totalChunksByTurn = <String, int>{};
    final turnOrder = <String>[];
    for (final line in const LineSplitter().convert(logText)) {
      final match = _chunkLine.firstMatch(line.trimRight());
      if (match == null) continue;
      final turnId = match.group(1)!;
      if (!chunksByTurn.containsKey(turnId)) turnOrder.add(turnId);
      chunksByTurn.putIfAbsent(turnId, () => {})[int.parse(match.group(2)!)] = match.group(4)!;
      totalChunksByTurn[turnId] = int.parse(match.group(3)!);
    }
    final turns = <Map<String, dynamic>>[];
    for (final turnId in turnOrder) {
      final chunks = chunksByTurn[turnId]!;
      final totalChunks = totalChunksByTurn[turnId]!;
      if (chunks.length != totalChunks) continue;
      try {
        final turnData = jsonDecode([for (var part = 1; part <= totalChunks; part++) chunks[part]].join());
        if (turnData is Map<String, dynamic>) turns.add(turnData);
      } on FormatException {
        continue;
      }
    }
    return turns;
  }

  /// Sustituye cada carácter no ASCII por su escape JSON `\uXXXX`.
  ///
  /// Trabaja con unidades UTF-16, así que los caracteres fuera del plano
  /// básico (emojis) quedan como dos escapes, que es lo que espera JSON.
  static String _asciiOnly(String json) {
    final asciiJson = StringBuffer();
    for (final codeUnit in json.codeUnits) {
      if (codeUnit < 0x80) {
        asciiJson.writeCharCode(codeUnit);
      } else {
        asciiJson.write('\\u${codeUnit.toRadixString(16).padLeft(4, '0')}');
      }
    }
    return asciiJson.toString();
  }
}

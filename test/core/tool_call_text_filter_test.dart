// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tests del filtro que quita del texto las llamadas a herramientas.

import 'package:co_mundo/core/text/tool_call_text_filter.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pasa [text] por el filtro en trozos de [pieceLength] caracteres, como llegarían los tokens.
String filterInPieces(String text, {int pieceLength = 3}) {
  final filter = ToolCallTextFilter();
  final output = StringBuffer();
  for (var start = 0; start < text.length; start += pieceLength) {
    final end = (start + pieceLength).clamp(0, text.length);
    output.write(filter.add(text.substring(start, end)));
  }
  output.write(filter.close());
  return output.toString();
}

void main() {
  const leakedCall =
      '{"role":"assistant","tool_calls":[{"type":"function","function":{"name":"show_diagram",'
      '"arguments":{"topic":"plant_parts"}}}]}';

  test('quita la llamada filtrada entre dos frases (caso real del móvil)', () {
    final text = '¡Claro que sí! Mira, te muestro un diagrama.\n\n$leakedCall¡Las raíces son como las piernas!';
    expect(filterInPieces(text), '¡Claro que sí! Mira, te muestro un diagrama.\n\n¡Las raíces son como las piernas!');
  });

  test('funciona con cualquier tamaño de fragmento', () {
    const text = 'Antes. $leakedCall Después.';
    for (final pieceLength in [1, 2, 5, 17, 400]) {
      expect(filterInPieces(text, pieceLength: pieceLength), 'Antes.  Después.', reason: 'trozos de $pieceLength');
    }
  });

  test('respeta llaves y comillas escapadas dentro de las cadenas de la llamada', () {
    const call = r'{"tool_calls":[{"arguments":{"note":"una } y un \" dentro"}}]}';
    expect(filterInPieces('Hola $call adiós'), 'Hola  adiós');
  });

  test('deja pasar llaves que no son llamadas', () {
    expect(filterInPieces('Un conjunto {a, b} y {{doble}}.'), 'Un conjunto {a, b} y {{doble}}.');
    expect(filterInPieces('Termina en llave {'), 'Termina en llave {');
  });

  test('descarta una llamada que se queda sin cerrar', () {
    expect(filterInPieces('Texto {"role":"assistant","tool_ca'), 'Texto ');
  });
}

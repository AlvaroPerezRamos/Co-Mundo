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
///
/// Las llamadas con la sintaxis de Gemma que el filtro reconozca se añaden a [textualCalls].
String filterInPieces(String text, {int pieceLength = 3, List<TextualToolCall>? textualCalls}) {
  final filter = ToolCallTextFilter(textualToolNames: const ['show_diagram'], onTextualToolCall: textualCalls?.add);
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

  test('separa con un espacio el texto que quedaría pegado tras quitar la llamada', () {
    // Caso real del móvil: «…el ciclo del agua.El agua se evapora…».
    expect(
      filterInPieces('Mira el ciclo del agua.${leakedCall}El agua se evapora.'),
      'Mira el ciclo del agua. El agua se evapora.',
    );
    expect(filterInPieces('Mira.\n${leakedCall}El agua.'), 'Mira.\nEl agua.', reason: 'ya hay un salto de línea');
    expect(filterInPieces('${leakedCall}El agua.'), 'El agua.', reason: 'no hay texto antes');
  });

  test('tras una llamada que ejecuta la librería, el texto nuevo no queda pegado', () {
    final filter = ToolCallTextFilter();
    final firstGeneration = filter.add('Mira el ciclo del agua.');
    filter.markToolCallBoundary();
    expect('$firstGeneration${filter.add('El agua se evapora.')}', 'Mira el ciclo del agua. El agua se evapora.');
  });

  test('descarta una llamada que se queda sin cerrar', () {
    expect(filterInPieces('Texto {"role":"assistant","tool_ca'), 'Texto ');
  });

  group('sintaxis propia de Gemma', () {
    // Caso real del móvil (4 años, «¿Por qué llueve?»): la llamada salía en la burbuja y no se enseñaba el dibujo.
    const textualCall = 'show_diagram{topic:<|"|>water_cycle<|"|>}';

    test('quita la llamada y avisa del tema, con cualquier tamaño de fragmento', () {
      for (final pieceLength in [1, 2, 3, 7, 400]) {
        final textualCalls = <TextualToolCall>[];
        final visibleText = filterInPieces(
          '$textualCall\nEl agua va arriba. Luego baja.',
          pieceLength: pieceLength,
          textualCalls: textualCalls,
        );
        expect(visibleText, '\nEl agua va arriba. Luego baja.', reason: 'trozos de $pieceLength');
        expect(textualCalls.single.name, 'show_diagram');
        expect(textualCalls.single.arguments, {'topic': 'water_cycle'});
      }
    });

    test('reconoce también la llamada precedida de «call:» y en medio de una frase', () {
      final textualCalls = <TextualToolCall>[];
      expect(
        filterInPieces('Mira. call:$textualCall Es el ciclo del agua.', textualCalls: textualCalls),
        'Mira.  Es el ciclo del agua.',
      );
      expect(textualCalls.single.arguments['topic'], 'water_cycle');
    });

    test('deja pasar el texto normal que empieza igual que una llamada', () {
      const text = 'show, shows y show_time{x}; call: llama. Cosas con s y c.';
      expect(filterInPieces(text), text);
    });

    test('no confunde una herramienta que no conoce', () {
      const text = 'other_tool{topic:<|"|>x<|"|>}';
      expect(filterInPieces(text), text);
    });
  });
}

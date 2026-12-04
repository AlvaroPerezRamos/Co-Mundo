// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Tests de que todos los fondos y aspectos del personaje se dibujan sin errores.

import 'package:co_mundo/domain/models/buddy_look.dart';
import 'package:co_mundo/presentation/widgets/buddy_character.dart';
import 'package:co_mundo/presentation/widgets/scene_backdrop.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Envuelve [child] con lo mínimo que necesita para dibujarse.
Widget testFrame(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(child: child),
);

void main() {
  testWidgets('cada fondo se dibuja y avanza su animación sin errores', (tester) async {
    for (final background in SceneBackground.values) {
      await tester.pumpWidget(
        testFrame(
          SizedBox(
            width: 400,
            height: 800,
            child: SceneBackdrop(background: background, child: const SizedBox.expand()),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull, reason: 'fondo ${background.name}');
    }
    // Desmonta el fondo para parar su animación antes de terminar el test.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cada color y cada antena del personaje se dibujan sin errores', (tester) async {
    final isTalking = ValueNotifier(false);
    final spokenWordCount = ValueNotifier(0);
    addTearDown(isTalking.dispose);
    addTearDown(spokenWordCount.dispose);

    for (final color in BuddyColor.values) {
      for (final antennaTip in AntennaTip.values) {
        await tester.pumpWidget(
          testFrame(
            BuddyCharacter(
              mood: BuddyMood.idle,
              isTalking: isTalking,
              spokenWordCount: spokenWordCount,
              look: BuddyLook(color: color, antennaTip: antennaTip),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: '${color.name} con ${antennaTip.name}');
      }
    }
    // Desmonta el personaje para cancelar su temporizador de parpadeo.
    await tester.pumpWidget(const SizedBox());
  });
}

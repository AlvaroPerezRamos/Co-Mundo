// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Colores y tema visual de la app.

/// Colores y tema visual de la app.
library;

import 'package:material_ui/material_ui.dart';

/// Paleta suave de la app: colores cálidos y sin estridencias.
abstract final class Palette {
  /// Fondo general.
  static const Color cream = Color(0xFFFFF6E9);

  /// Cielo (parte superior del degradado de fondo).
  static const Color sky = Color(0xFFDDEFFF);

  /// Cielo oscuro (fondo de la barra de progreso).
  static const Color skyDeep = Color(0xFFB7D9F2);

  /// Párpado del ojo.
  static const Color eyelid = Color(0xFFFFE3B8);

  /// Sombra del párpado; también es el color de acento de la app.
  static const Color eyelidShade = Color(0xFFF2A65A);

  /// Blanco del ojo.
  static const Color eyeWhite = Color(0xFFFFFFFF);

  /// Color de los trazos y del texto.
  static const Color ink = Color(0xFF3A2B24);

  /// Rojo del botón de parar y de las acciones destructivas.
  static const Color stop = Color(0xFFE2574C);

  /// Oreja.
  static const Color ear = Color(0xFFFFC7C2);

  /// Sombra de la oreja.
  static const Color earShade = Color(0xFFE8897F);

  /// Interior de la oreja.
  static const Color earInner = Color(0xFFFF9B93);

  /// Cuerpo del personaje.
  static const Color body = Color(0xFFFFD37A);

  /// Sombra del cuerpo del personaje.
  static const Color bodyShade = Color(0xFFF0B34E);

  /// Mofletes del personaje.
  static const Color cheek = Color(0xFFFF9AA2);

  /// Burbuja de diálogo.
  static const Color bubble = Color(0xFFFFFFFF);
}

/// Tema de Material de la app.
abstract final class AppTheme {
  /// Tema claro, el único que usa la app.
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: Palette.eyelidShade,
      brightness: Brightness.light,
      surface: Palette.cream,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Palette.cream,
      fontFamily: 'Nunito',
      appBarTheme: const AppBarTheme(
        backgroundColor: Palette.cream,
        foregroundColor: Palette.ink,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }
}

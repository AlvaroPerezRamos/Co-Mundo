import 'package:flutter/material.dart';

/// Paleta suave de la app. Colores cálidos, sin estridencias.
class Palette {
  Palette._();

  static const cream = Color(0xFFFFF6E9);
  static const sky = Color(0xFFDDEFFF);
  static const skyDeep = Color(0xFFB7D9F2);

  static const eyeLid = Color(0xFFFFE3B8);
  static const eyeLidShade = Color(0xFFF2A65A);
  static const eyeWhite = Color(0xFFFFFFFF);

  static const ink = Color(0xFF3A2B24);
  static const stop = Color(0xFFE2574C);

  static const ear = Color(0xFFFFC7C2);
  static const earShade = Color(0xFFE8897F);
  static const earInner = Color(0xFFFF9B93);

  static const body = Color(0xFFFFD37A);
  static const bodyShade = Color(0xFFF0B34E);
  static const cheek = Color(0xFFFF9AA2);

  static const bubble = Color(0xFFFFFFFF);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: Palette.eyeLidShade,
      brightness: Brightness.light,
      surface: Palette.cream,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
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

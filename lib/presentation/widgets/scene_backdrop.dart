// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Fondo animado de la pantalla del niño: cielo, atardecer, noche o bosque.

/// Fondo animado de la pantalla del niño: cielo, atardecer, noche o bosque.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/buddy_look.dart';

/// Colores del degradado de cada fondo, de arriba abajo.
///
/// La parte de abajo es siempre clara: ahí están el ojo, la oreja y la
/// burbuja, pensados para un fondo claro.
extension SceneBackgroundColors on SceneBackground {
  /// Degradado vertical del fondo.
  List<Color> get gradientColors => switch (this) {
    SceneBackground.daySky => const [Palette.sky, Palette.cream],
    SceneBackground.sunset => const [Color(0xFFFFC59E), Color(0xFFFFE3D0), Palette.cream],
    SceneBackground.night => const [Color(0xFF34406F), Color(0xFF7E82BD), Color(0xFFDDD8F2)],
    SceneBackground.forest => const [Color(0xFFD8F0DC), Color(0xFFF3F6E4)],
  };
}

/// Fondo de [background] detrás de [child], con decoraciones que se mueven
/// muy despacio (nubes, estrellas que titilan…).
class SceneBackdrop extends StatefulWidget {
  /// Crea el fondo.
  const SceneBackdrop({super.key, required this.background, required this.child});

  /// Fondo elegido.
  final SceneBackground background;

  /// Contenido que va encima.
  final Widget child;

  @override
  State<SceneBackdrop> createState() => _SceneBackdropState();
}

class _SceneBackdropState extends State<SceneBackdrop> with SingleTickerProviderStateMixin {
  /// Una vuelta completa de las decoraciones; lento para no distraer.
  late final AnimationController _drift = AnimationController(vsync: this, duration: const Duration(seconds: 40))
    ..repeat();

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: widget.background.gradientColors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _drift,
              builder: (_, _) => CustomPaint(painter: _SceneDecorationsPainter(widget.background, _drift.value)),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Dibuja las decoraciones de cada fondo con primitivas de Canvas (sin imágenes).
class _SceneDecorationsPainter extends CustomPainter {
  _SceneDecorationsPainter(this.background, this.driftProgress);

  /// Posiciones relativas fijas de las estrellas, para que no salten al repintar.
  static const List<(double, double, double)> _starPositions = [
    (0.08, 0.05, 0.0),
    (0.22, 0.14, 0.3),
    (0.37, 0.04, 0.6),
    (0.52, 0.18, 0.1),
    (0.64, 0.07, 0.8),
    (0.12, 0.26, 0.5),
    (0.30, 0.31, 0.9),
    (0.47, 0.27, 0.2),
    (0.90, 0.30, 0.7),
    (0.72, 0.24, 0.4),
  ];

  final SceneBackground background;
  final double driftProgress;

  @override
  void paint(Canvas canvas, Size size) {
    switch (background) {
      case SceneBackground.daySky:
        _paintClouds(canvas, size, Colors.white.withValues(alpha: 0.7));
      case SceneBackground.sunset:
        _paintSun(canvas, size);
        _paintClouds(canvas, size, const Color(0xFFFFF1F3).withValues(alpha: 0.6));
      case SceneBackground.night:
        _paintStars(canvas, size);
        _paintMoon(canvas, size);
      case SceneBackground.forest:
        _paintClouds(canvas, size, Colors.white.withValues(alpha: 0.6));
        _paintHills(canvas, size);
    }
  }

  /// Tres nubes que cruzan la pantalla de izquierda a derecha.
  void _paintClouds(Canvas canvas, Size size, Color cloudColor) {
    final cloudPaint = Paint()..color = cloudColor;
    void paintCloud(double startX, double relativeY, double scale) {
      final cloudX = ((startX + driftProgress) % 1.3 - 0.15) * size.width;
      final origin = Offset(cloudX, relativeY * size.height);
      canvas
        ..drawCircle(origin, 26 * scale, cloudPaint)
        ..drawCircle(origin + Offset(30 * scale, -12 * scale), 32 * scale, cloudPaint)
        ..drawCircle(origin + Offset(62 * scale, 0), 24 * scale, cloudPaint)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(origin.dx, origin.dy - 4 * scale, 62 * scale, 28 * scale),
            Radius.circular(14 * scale),
          ),
          cloudPaint,
        );
    }

    paintCloud(0.1, 0.10, 1.0);
    paintCloud(0.65, 0.22, 0.7);
    paintCloud(1.05, 0.06, 0.8);
  }

  /// Sol bajo con un halo, en el lado contrario al sol de la zona de padres.
  void _paintSun(Canvas canvas, Size size) {
    final sunCenter = Offset(size.width * 0.22, size.height * 0.30);
    final sunRadius = size.width * 0.11;
    canvas
      ..drawCircle(sunCenter, sunRadius * 1.6, Paint()..color = const Color(0xFFFFE6A8).withValues(alpha: 0.45))
      ..drawCircle(sunCenter, sunRadius, Paint()..color = const Color(0xFFFFD27A));
  }

  /// Estrellas que titilan, cada una con su propio ritmo.
  void _paintStars(Canvas canvas, Size size) {
    for (final (relativeX, relativeY, phase) in _starPositions) {
      final twinkle = 0.45 + 0.55 * (0.5 + 0.5 * math.sin((driftProgress * 8 + phase) * 2 * math.pi));
      canvas.drawCircle(
        Offset(relativeX * size.width, relativeY * size.height),
        2.2,
        Paint()..color = Colors.white.withValues(alpha: twinkle),
      );
    }
  }

  /// Luna llena con un halo suave, a la izquierda (el sol de padres está a la derecha).
  void _paintMoon(Canvas canvas, Size size) {
    final moonCenter = Offset(size.width * 0.16, size.height * 0.12);
    final moonRadius = size.width * 0.07;
    canvas
      ..drawCircle(moonCenter, moonRadius * 1.7, Paint()..color = const Color(0xFFFFF4C9).withValues(alpha: 0.18))
      ..drawCircle(moonCenter, moonRadius, Paint()..color = const Color(0xFFFFF4C9))
      ..drawCircle(
        moonCenter + Offset(-moonRadius * 0.3, moonRadius * 0.2),
        moonRadius * 0.18,
        Paint()..color = const Color(0xFFEDE0A8),
      );
  }

  /// Dos colinas al fondo con árboles sencillos, suaves para no tapar los controles.
  void _paintHills(Canvas canvas, Size size) {
    final backHill = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(size.width * 0.3, size.height * 0.64, size.width * 0.62, size.height * 0.74)
      ..quadraticBezierTo(size.width * 0.85, size.height * 0.80, size.width, size.height * 0.70)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final frontHill = Path()
      ..moveTo(0, size.height * 0.88)
      ..quadraticBezierTo(size.width * 0.45, size.height * 0.76, size.width, size.height * 0.86)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(backHill, Paint()..color = const Color(0xFFB9DDB4).withValues(alpha: 0.8))
      ..drawPath(frontHill, Paint()..color = const Color(0xFF9FCF99).withValues(alpha: 0.8));

    final treePaint = Paint()..color = const Color(0xFF7DB977);
    final trunkPaint = Paint()..color = const Color(0xFFB08A6A);
    void paintTree(double relativeX, double relativeY, double treeHeight) {
      final treeBase = Offset(relativeX * size.width, relativeY * size.height);
      canvas
        ..drawRect(
          Rect.fromCenter(
            center: treeBase + Offset(0, -treeHeight * 0.1),
            width: treeHeight * 0.12,
            height: treeHeight * 0.2,
          ),
          trunkPaint,
        )
        ..drawPath(
          Path()
            ..moveTo(treeBase.dx, treeBase.dy - treeHeight)
            ..lineTo(treeBase.dx - treeHeight * 0.32, treeBase.dy - treeHeight * 0.18)
            ..lineTo(treeBase.dx + treeHeight * 0.32, treeBase.dy - treeHeight * 0.18)
            ..close(),
          treePaint,
        );
    }

    paintTree(0.14, 0.73, size.height * 0.08);
    paintTree(0.24, 0.71, size.height * 0.06);
    paintTree(0.82, 0.76, size.height * 0.07);
  }

  @override
  bool shouldRepaint(covariant _SceneDecorationsPainter oldDelegate) =>
      oldDelegate.driftProgress != driftProgress || oldDelegate.background != background;
}

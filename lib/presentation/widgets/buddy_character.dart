// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: El personaje: un amigo redondo que respira, parpadea, mira, piensa y habla.

/// El personaje: un amigo redondo que respira, parpadea, mira, piensa y habla.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/buddy_look.dart';

/// Colores del cuerpo de un [BuddyColor].
typedef BodyColors = ({Color light, Color body, Color shade, Color cheek});

/// Colores del cuerpo de cada [BuddyColor].
///
/// `light`, `body` y `shade` van de dentro afuera en el degradado del cuerpo
/// (la sombra pinta también la antena). `cheek` es el de los mofletes: en el
/// cuerpo rosa, el rosa de siempre apenas se distingue y se oscurece.
extension BuddyBodyColors on BuddyColor {
  /// Brillo, color principal, sombra y mofletes.
  BodyColors get bodyColors => switch (this) {
    BuddyColor.sunny => (
      light: const Color(0xFFFFE2BF),
      body: Palette.body,
      shade: Palette.bodyShade,
      cheek: Palette.cheek,
    ),
    BuddyColor.mint => (
      light: const Color(0xFFE3FFF1),
      body: const Color(0xFFA8E6C5),
      shade: const Color(0xFF6FC59B),
      cheek: Palette.cheek,
    ),
    BuddyColor.berry => (
      light: const Color(0xFFFFE4EE),
      body: const Color(0xFFFFB3CB),
      shade: const Color(0xFFEE8AAB),
      cheek: const Color(0xFFE0607F),
    ),
    BuddyColor.lavender => (
      light: const Color(0xFFF1EAFF),
      body: const Color(0xFFC9B6F2),
      shade: const Color(0xFFA28BDB),
      cheek: Palette.cheek,
    ),
  };
}

/// Expresión del personaje, derivada de la fase de la app.
enum BuddyMood {
  /// Dormido (el modelo se está cargando).
  sleeping,

  /// En reposo.
  idle,

  /// Mirando por la cámara.
  looking,

  /// Escuchando al niño.
  listening,

  /// Pensando la respuesta.
  thinking,

  /// Hablando.
  talking,
}

/// Dibujo animado del personaje.
///
/// [isTalking] viene de la síntesis de voz (inicio y fin) y [spokenWordCount]
/// de cada palabra dicha: así la boca se mueve exactamente mientras suena la voz.
class BuddyCharacter extends StatefulWidget {
  /// Crea el personaje.
  const BuddyCharacter({
    super.key,
    required this.mood,
    required this.isTalking,
    required this.spokenWordCount,
    this.size = 240,
    this.onTap,
    this.look = const BuddyLook(),
  });

  /// Expresión actual.
  final BuddyMood mood;

  /// `true` mientras suena la voz.
  final ValueListenable<bool> isTalking;

  /// Se incrementa con cada palabra pronunciada.
  final ValueListenable<int> spokenWordCount;

  /// Ancho del personaje en píxeles lógicos.
  final double size;

  /// Acción al tocar al personaje (interrumpirlo).
  final VoidCallback? onTap;

  /// Color del cuerpo y remate de la antena (el fondo no lo pinta este widget).
  final BuddyLook look;

  @override
  State<BuddyCharacter> createState() => _BuddyCharacterState();
}

class _BuddyCharacterState extends State<BuddyCharacter> with TickerProviderStateMixin {
  late final AnimationController _breathing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);
  late final AnimationController _blinking = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final AnimationController _mouthOpening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 170),
  );
  late final AnimationController _idleLoop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  late final AnimationController _moodBounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  Timer? _nextBlinkTimer;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _scheduleBlink();
    widget.isTalking.addListener(_handleTalkingChanged);
    widget.spokenWordCount.addListener(_handleWordSpoken);
  }

  @override
  void didUpdateWidget(covariant BuddyCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) _moodBounce.forward(from: 0);
  }

  /// Parpadea cada 1,8–4,4 s; a veces hace un doble parpadeo.
  void _scheduleBlink() {
    _nextBlinkTimer = Timer(Duration(milliseconds: 1800 + _random.nextInt(2600)), () async {
      if (!mounted) return;
      await _blinking.forward();
      if (!mounted) return;
      await _blinking.reverse();
      if (_random.nextDouble() < 0.2 && mounted) {
        await _blinking.forward();
        if (mounted) await _blinking.reverse();
      }
      if (mounted) _scheduleBlink();
    });
  }

  void _handleTalkingChanged() {
    if (widget.isTalking.value) {
      _mouthOpening.repeat(reverse: true);
    } else {
      _mouthOpening.animateTo(0, duration: const Duration(milliseconds: 120));
    }
  }

  /// Cada palabra provoca un «bocado» extra con una apertura distinta.
  void _handleWordSpoken() {
    if (!widget.isTalking.value) return;
    _mouthOpening.duration = Duration(milliseconds: 120 + _random.nextInt(110));
    _mouthOpening
      ..forward(from: 0.2)
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _nextBlinkTimer?.cancel();
    widget.isTalking.removeListener(_handleTalkingChanged);
    widget.spokenWordCount.removeListener(_handleWordSpoken);
    _breathing.dispose();
    _blinking.dispose();
    _mouthOpening.dispose();
    _idleLoop.dispose();
    _moodBounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_breathing, _blinking, _mouthOpening, _idleLoop, _moodBounce, widget.isTalking]),
        builder: (context, _) {
          final breathingAmount = Curves.easeInOut.transform(_breathing.value);
          final bounceAmount = math.sin(_moodBounce.value * math.pi) * (1 - _moodBounce.value);
          return SizedBox(
            width: widget.size,
            height: widget.size * 1.12,
            child: CustomPaint(
              painter: _BuddyPainter(
                mood: widget.mood,
                breathing: breathingAmount,
                blinking: _blinking.value,
                mouthOpening: widget.isTalking.value ? _mouthOpening.value : 0,
                isTalking: widget.isTalking.value,
                loopProgress: _idleLoop.value,
                bounce: bounceAmount,
                bodyColors: widget.look.color.bodyColors,
                antennaTip: widget.look.antennaTip,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Dibuja el personaje con primitivas de Canvas (sin imágenes).
class _BuddyPainter extends CustomPainter {
  _BuddyPainter({
    required this.mood,
    required this.breathing,
    required this.blinking,
    required this.mouthOpening,
    required this.isTalking,
    required this.loopProgress,
    required this.bounce,
    required this.bodyColors,
    required this.antennaTip,
  });

  final BuddyMood mood;
  final double breathing;
  final double blinking;
  final double mouthOpening;
  final bool isTalking;
  final double loopProgress;
  final double bounce;
  final BodyColors bodyColors;
  final AntennaTip antennaTip;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final radius = width * 0.42;
    final centerX = width / 2;
    final centerY = size.height * 0.58 - bounce * width * 0.06 - breathing * width * 0.012;

    // Sombra en el suelo.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, size.height * 0.97),
        width: radius * (1.5 - breathing * 0.08),
        height: radius * 0.22,
      ),
      Paint()..color = Palette.ink.withValues(alpha: 0.10),
    );

    // Cuerpo: se ensancha y se estira un poco al respirar.
    canvas
      ..save()
      ..translate(centerX, centerY)
      ..scale(1 + breathing * 0.035, 1 - breathing * 0.025 + bounce * 0.05);
    final bodyRect = Rect.fromCenter(center: Offset.zero, width: radius * 2, height: radius * 1.86);
    canvas.drawOval(
      bodyRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [bodyColors.light, bodyColors.body, bodyColors.shade],
          stops: [0, 0.55, 1],
        ).createShader(bodyRect),
    );
    // Brillo.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-radius * 0.42, -radius * 0.55), width: radius * 0.42, height: radius * 0.22),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    _paintAntenna(canvas, radius);
    _paintFace(canvas, radius);
    canvas.restore();

    if (mood == BuddyMood.thinking) {
      _paintThinkingDots(canvas, Offset(centerX + radius * 0.75, centerY - radius * 1.05), radius);
    }
    if (mood == BuddyMood.sleeping) {
      _paintSnoring(canvas, Offset(centerX + radius * 0.6, centerY - radius * 0.95), radius);
    }
  }

  /// Antena con bolita; se balancea más al pensar o escuchar.
  void _paintAntenna(Canvas canvas, double radius) {
    final swayAngle = (mood == BuddyMood.thinking || mood == BuddyMood.listening)
        ? math.sin(loopProgress * 2 * math.pi) * 0.25
        : math.sin(breathing * math.pi) * 0.06;
    final base = Offset(0, -radius * 0.92);
    final tip = base + Offset(math.sin(swayAngle) * radius * 0.32, -radius * 0.30);
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(base.dx + radius * 0.05, base.dy - radius * 0.2, tip.dx, tip.dy),
      Paint()
        ..color = bodyColors.shade
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.05
        ..strokeCap = StrokeCap.round,
    );
    _paintAntennaTip(canvas, tip, radius);
  }

  /// Remate de la antena en [tip]: bolita, estrella, corazón o flor.
  void _paintAntennaTip(Canvas canvas, Offset tip, double radius) {
    final tipPaint = Paint()..color = Palette.cheek;
    switch (antennaTip) {
      case AntennaTip.ball:
        canvas.drawCircle(tip, radius * 0.09, tipPaint);
      case AntennaTip.star:
        final starPath = Path();
        const starPoints = 5;
        for (var pointIndex = 0; pointIndex < starPoints * 2; pointIndex++) {
          // Alterna puntas (radio grande) y huecos (radio pequeño), empezando arriba.
          final pointRadius = radius * (pointIndex.isEven ? 0.14 : 0.06);
          final angle = -math.pi / 2 + pointIndex * math.pi / starPoints;
          final point = tip + Offset(math.cos(angle) * pointRadius, math.sin(angle) * pointRadius);
          if (pointIndex == 0) {
            starPath.moveTo(point.dx, point.dy);
          } else {
            starPath.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(starPath..close(), tipPaint);
      case AntennaTip.heart:
        final heartSize = radius * 0.13;
        canvas.drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy + heartSize * 0.9)
            ..cubicTo(
              tip.dx - heartSize * 1.4,
              tip.dy - heartSize * 0.1,
              tip.dx - heartSize * 0.6,
              tip.dy - heartSize * 1.1,
              tip.dx,
              tip.dy - heartSize * 0.35,
            )
            ..cubicTo(
              tip.dx + heartSize * 0.6,
              tip.dy - heartSize * 1.1,
              tip.dx + heartSize * 1.4,
              tip.dy - heartSize * 0.1,
              tip.dx,
              tip.dy + heartSize * 0.9,
            )
            ..close(),
          tipPaint,
        );
      case AntennaTip.flower:
        const petalCount = 5;
        for (var petalIndex = 0; petalIndex < petalCount; petalIndex++) {
          final angle = -math.pi / 2 + petalIndex * 2 * math.pi / petalCount;
          canvas.drawCircle(
            tip + Offset(math.cos(angle) * radius * 0.075, math.sin(angle) * radius * 0.075),
            radius * 0.06,
            tipPaint,
          );
        }
        canvas.drawCircle(tip, radius * 0.05, Paint()..color = const Color(0xFFFFE08A));
    }
  }

  void _paintFace(Canvas canvas, double radius) {
    final inkPaint = Paint()..color = Palette.ink;
    // Mirada: arriba al pensar, hacia la oreja al escuchar y hacia el ojo al mirar.
    final gazeOffset = switch (mood) {
      BuddyMood.thinking => Offset(math.sin(loopProgress * 2 * math.pi) * radius * 0.05, -radius * 0.08),
      BuddyMood.listening => Offset(radius * 0.07, radius * 0.01),
      BuddyMood.looking => Offset(-radius * 0.07, radius * 0.03),
      _ => Offset.zero,
    };
    final eyeY = -radius * 0.12;
    for (final side in const [-1.0, 1.0]) {
      final eyeCenter = Offset(side * radius * 0.36, eyeY);
      if (mood == BuddyMood.sleeping) {
        // Ojos cerrados: arquitos.
        canvas.drawArc(
          Rect.fromCenter(center: eyeCenter, width: radius * 0.26, height: radius * 0.18),
          0.2,
          math.pi - 0.4,
          false,
          Paint()
            ..color = Palette.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = radius * 0.045
            ..strokeCap = StrokeCap.round,
        );
        continue;
      }
      final eyeOpenness = 1 - blinking;
      final eyeHeight = radius * 0.30 * math.max(eyeOpenness, 0.08);
      canvas.drawOval(
        Rect.fromCenter(center: eyeCenter + gazeOffset, width: radius * 0.24, height: eyeHeight),
        inkPaint,
      );
      if (eyeOpenness > 0.5) {
        // Brillos en los ojos.
        canvas
          ..drawCircle(
            eyeCenter + gazeOffset + Offset(radius * 0.04, -radius * 0.06),
            radius * 0.045,
            Paint()..color = Colors.white,
          )
          ..drawCircle(
            eyeCenter + gazeOffset + Offset(-radius * 0.035, radius * 0.05),
            radius * 0.02,
            Paint()..color = Colors.white70,
          );
      }
    }
    // Mofletes.
    final cheekPaint = Paint()..color = bodyColors.cheek.withValues(alpha: 0.55);
    canvas
      ..drawOval(
        Rect.fromCenter(center: Offset(-radius * 0.62, radius * 0.14), width: radius * 0.3, height: radius * 0.17),
        cheekPaint,
      )
      ..drawOval(
        Rect.fromCenter(center: Offset(radius * 0.62, radius * 0.14), width: radius * 0.3, height: radius * 0.17),
        cheekPaint,
      );
    _paintMouth(canvas, radius);
  }

  void _paintMouth(Canvas canvas, double radius) {
    final mouthCenter = Offset(0, radius * 0.2);
    final strokePaint = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.05
      ..strokeCap = StrokeCap.round;
    if (isTalking) {
      // Boca abierta que sube y baja con la voz.
      final mouthHeight = radius * (0.06 + 0.22 * mouthOpening);
      final mouthRect = Rect.fromCenter(
        center: mouthCenter + Offset(0, mouthHeight * 0.25),
        width: radius * (0.30 + 0.06 * mouthOpening),
        height: mouthHeight,
      );
      canvas
        ..drawRRect(RRect.fromRectAndRadius(mouthRect, Radius.circular(radius * 0.2)), Paint()..color = Palette.ink)
        ..drawOval(
          Rect.fromCenter(
            center: mouthRect.bottomCenter - Offset(0, mouthHeight * 0.25),
            width: mouthRect.width * 0.55,
            height: mouthHeight * 0.35,
          ),
          Paint()..color = const Color(0xFFFF7B8A),
        );
      return;
    }
    switch (mood) {
      case BuddyMood.listening:
        // «o» de atención.
        canvas.drawOval(
          Rect.fromCenter(center: mouthCenter + Offset(0, radius * 0.03), width: radius * 0.13, height: radius * 0.16),
          Paint()..color = Palette.ink,
        );
      case BuddyMood.thinking:
        // Boca torcida, pensativa.
        canvas.drawPath(
          Path()
            ..moveTo(mouthCenter.dx - radius * 0.12, mouthCenter.dy + radius * 0.04)
            ..quadraticBezierTo(
              mouthCenter.dx,
              mouthCenter.dy - radius * 0.02,
              mouthCenter.dx + radius * 0.14,
              mouthCenter.dy,
            ),
          strokePaint,
        );
      case BuddyMood.sleeping:
        canvas.drawOval(
          Rect.fromCenter(center: mouthCenter, width: radius * 0.1, height: radius * 0.08),
          Paint()..color = Palette.ink,
        );
      case BuddyMood.looking:
        // Sonrisa abierta de emoción.
        canvas.drawPath(
          Path()
            ..moveTo(mouthCenter.dx - radius * 0.18, mouthCenter.dy - radius * 0.02)
            ..quadraticBezierTo(
              mouthCenter.dx,
              mouthCenter.dy + radius * 0.28,
              mouthCenter.dx + radius * 0.18,
              mouthCenter.dy - radius * 0.02,
            )
            ..close(),
          Paint()..color = Palette.ink,
        );
      case BuddyMood.idle || BuddyMood.talking:
        canvas.drawArc(
          Rect.fromCenter(center: mouthCenter, width: radius * 0.36, height: radius * 0.26),
          0.25,
          math.pi - 0.5,
          false,
          strokePaint,
        );
    }
  }

  void _paintThinkingDots(Canvas canvas, Offset origin, double radius) {
    for (var dotIndex = 0; dotIndex < 3; dotIndex++) {
      final dotPhase = (loopProgress + dotIndex * 0.18) % 1.0;
      final lift = math.sin(dotPhase * math.pi * 2).clamp(0.0, 1.0) * radius * 0.12;
      canvas.drawCircle(
        origin + Offset(dotIndex * radius * 0.2, -lift - dotIndex * radius * 0.1),
        radius * (0.055 + dotIndex * 0.02),
        Paint()..color = Colors.white.withValues(alpha: 0.95),
      );
    }
  }

  void _paintSnoring(Canvas canvas, Offset origin, double radius) {
    for (var letterIndex = 0; letterIndex < 3; letterIndex++) {
      final letterProgress = (loopProgress + letterIndex / 3) % 1.0;
      final letterPainter = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: radius * (0.16 + letterProgress * 0.14),
            color: Palette.ink.withValues(alpha: (1 - letterProgress) * 0.6),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      letterPainter.paint(canvas, origin + Offset(letterProgress * radius * 0.3, -letterProgress * radius * 0.6));
    }
  }

  @override
  bool shouldRepaint(covariant _BuddyPainter oldDelegate) => true;
}

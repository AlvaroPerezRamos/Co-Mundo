import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Expresión del personaje (derivada de la fase de la app).
enum BuddyMood { sleeping, idle, looking, listening, thinking, talking }

/// El amigo redondo: respira, parpadea, mira, piensa y habla.
///
/// [talking] viene del TTS (inicio/fin) y [wordTick] de cada palabra dicha:
/// así la boca se mueve exactamente mientras suena la voz.
class BuddyCharacter extends StatefulWidget {
  const BuddyCharacter({
    super.key,
    required this.mood,
    required this.talking,
    required this.wordTick,
    this.size = 240,
    this.onTap,
  });

  final BuddyMood mood;
  final ValueNotifier<bool> talking;
  final ValueNotifier<int> wordTick;
  final double size;
  final VoidCallback? onTap;

  @override
  State<BuddyCharacter> createState() => _BuddyCharacterState();
}

class _BuddyCharacterState extends State<BuddyCharacter> with TickerProviderStateMixin {
  late final AnimationController _breath =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat(reverse: true);
  late final AnimationController _blink =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
  late final AnimationController _mouth =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 170));
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  late final AnimationController _bounce =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Timer? _blinkTimer;
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _scheduleBlink();
    widget.talking.addListener(_onTalking);
    widget.wordTick.addListener(_onWord);
  }

  @override
  void didUpdateWidget(covariant BuddyCharacter old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) _bounce.forward(from: 0);
  }

  void _scheduleBlink() {
    _blinkTimer = Timer(Duration(milliseconds: 1800 + _rng.nextInt(2600)), () async {
      if (!mounted) return;
      await _blink.forward();
      if (!mounted) return;
      await _blink.reverse();
      if (_rng.nextDouble() < 0.2 && mounted) {
        await _blink.forward();
        if (mounted) await _blink.reverse();
      }
      if (mounted) _scheduleBlink();
    });
  }

  void _onTalking() {
    if (widget.talking.value) {
      _mouth.repeat(reverse: true);
    } else {
      _mouth.animateTo(0, duration: const Duration(milliseconds: 120));
    }
  }

  void _onWord() {
    // Cada palabra: un pequeño "bocado" extra con distinta apertura.
    if (!widget.talking.value) return;
    _mouth.duration = Duration(milliseconds: 120 + _rng.nextInt(110));
    _mouth.forward(from: 0.2);
    _mouth.repeat(reverse: true);
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    widget.talking.removeListener(_onTalking);
    widget.wordTick.removeListener(_onWord);
    _breath.dispose();
    _blink.dispose();
    _mouth.dispose();
    _loop.dispose();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_breath, _blink, _mouth, _loop, _bounce, widget.talking]),
        builder: (context, _) {
          final breath = Curves.easeInOut.transform(_breath.value);
          final bounce = math.sin(_bounce.value * math.pi) * (1 - _bounce.value);
          return SizedBox(
            width: widget.size,
            height: widget.size * 1.12,
            child: CustomPaint(
              painter: _BuddyPainter(
                mood: widget.mood,
                breath: breath,
                blink: _blink.value,
                mouth: widget.talking.value ? _mouth.value : 0,
                talking: widget.talking.value,
                loop: _loop.value,
                bounce: bounce,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BuddyPainter extends CustomPainter {
  _BuddyPainter({
    required this.mood,
    required this.breath,
    required this.blink,
    required this.mouth,
    required this.talking,
    required this.loop,
    required this.bounce,
  });

  final BuddyMood mood;
  final double breath, blink, mouth, loop, bounce;
  final bool talking;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final r = w * 0.42;
    final cx = w / 2;
    final cy = size.height * 0.58 - bounce * w * 0.06 - breath * w * 0.012;

    // Sombra en el suelo.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, size.height * 0.97), width: r * (1.5 - breath * 0.08), height: r * 0.22),
      Paint()..color = Palette.ink.withValues(alpha: 0.10),
    );

    // Cuerpo: un "mochi" que respira (se ensancha y estira un poquito).
    final sx = 1 + breath * 0.035;
    final sy = 1 - breath * 0.025 + bounce * 0.05;
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(sx, sy);
    final bodyRect = Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.86);
    canvas.drawOval(
      bodyRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [Color(0xFFFFE2BF), Palette.body, Palette.bodyShade],
          stops: [0, 0.55, 1],
        ).createShader(bodyRect),
    );
    // Brillo.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-r * 0.42, -r * 0.55), width: r * 0.42, height: r * 0.22),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    // Antenita con bolita (se balancea al pensar/escuchar).
    final sway = (mood == BuddyMood.thinking || mood == BuddyMood.listening)
        ? math.sin(loop * 2 * math.pi) * 0.25
        : math.sin(breath * math.pi) * 0.06;
    final top = Offset(0, -r * 0.92);
    final tip = top + Offset(math.sin(sway) * r * 0.32, -r * 0.30);
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..quadraticBezierTo(top.dx + r * 0.05, top.dy - r * 0.2, tip.dx, tip.dy),
      Paint()
        ..color = Palette.bodyShade
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, r * 0.09, Paint()..color = Palette.cheek);

    _face(canvas, r);
    canvas.restore();

    if (mood == BuddyMood.thinking) _thinkingDots(canvas, Offset(cx + r * 0.75, cy - r * 1.05), r);
    if (mood == BuddyMood.sleeping) _zzz(canvas, Offset(cx + r * 0.6, cy - r * 0.95), r);
  }

  void _face(Canvas canvas, double r) {
    final ink = Paint()..color = Palette.ink;
    // Mirada: hacia arriba al pensar, a la derecha (oreja) al escuchar, a la izquierda (ojo) al mirar.
    final look = switch (mood) {
      BuddyMood.thinking => Offset(math.sin(loop * 2 * math.pi) * r * 0.05, -r * 0.08),
      BuddyMood.listening => Offset(r * 0.07, r * 0.01),
      BuddyMood.looking => Offset(-r * 0.07, r * 0.03),
      _ => Offset.zero,
    };
    final eyeY = -r * 0.12;
    for (final side in [-1.0, 1.0]) {
      final c = Offset(side * r * 0.36, eyeY);
      if (mood == BuddyMood.sleeping) {
        // Ojos cerrados: arquitos.
        canvas.drawArc(
          Rect.fromCenter(center: c, width: r * 0.26, height: r * 0.18),
          0.2,
          math.pi - 0.4,
          false,
          Paint()
            ..color = Palette.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.045
            ..strokeCap = StrokeCap.round,
        );
        continue;
      }
      final open = 1 - blink;
      final eyeH = r * 0.30 * math.max(open, 0.08);
      canvas.drawOval(Rect.fromCenter(center: c + look, width: r * 0.24, height: eyeH), ink);
      if (open > 0.5) {
        // Brillitos que lo hacen tierno.
        canvas.drawCircle(c + look + Offset(r * 0.04, -r * 0.06), r * 0.045, Paint()..color = Colors.white);
        canvas.drawCircle(c + look + Offset(-r * 0.035, r * 0.05), r * 0.02, Paint()..color = Colors.white70);
      }
    }
    // Mofletes.
    final cheek = Paint()..color = Palette.cheek.withValues(alpha: 0.55);
    canvas.drawOval(Rect.fromCenter(center: Offset(-r * 0.62, r * 0.14), width: r * 0.3, height: r * 0.17), cheek);
    canvas.drawOval(Rect.fromCenter(center: Offset(r * 0.62, r * 0.14), width: r * 0.3, height: r * 0.17), cheek);

    _mouth(canvas, r);
  }

  void _mouth(Canvas canvas, double r) {
    final c = Offset(0, r * 0.2);
    final stroke = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.05
      ..strokeCap = StrokeCap.round;
    if (talking) {
      // Boca abierta que sube y baja con la voz.
      final h = r * (0.06 + 0.22 * mouth);
      final rect = Rect.fromCenter(center: c + Offset(0, h * 0.25), width: r * (0.30 + 0.06 * mouth), height: h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(r * 0.2)), Paint()..color = Palette.ink);
      canvas.drawOval(
        Rect.fromCenter(center: rect.bottomCenter - Offset(0, h * 0.25), width: rect.width * 0.55, height: h * 0.35),
        Paint()..color = const Color(0xFFFF7B8A),
      );
      return;
    }
    switch (mood) {
      case BuddyMood.listening:
        // "o" de atención.
        canvas.drawOval(Rect.fromCenter(center: c + Offset(0, r * 0.03), width: r * 0.13, height: r * 0.16), Paint()..color = Palette.ink);
      case BuddyMood.thinking:
        // Boquita de lado, pensativa.
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.12, c.dy + r * 0.04)
            ..quadraticBezierTo(c.dx, c.dy - r * 0.02, c.dx + r * 0.14, c.dy + r * 0.0),
          stroke,
        );
      case BuddyMood.sleeping:
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 0.1, height: r * 0.08), Paint()..color = Palette.ink);
      case BuddyMood.looking:
        // Sonrisa emocionada (abierta).
        final p = Path()
          ..moveTo(c.dx - r * 0.18, c.dy - r * 0.02)
          ..quadraticBezierTo(c.dx, c.dy + r * 0.28, c.dx + r * 0.18, c.dy - r * 0.02)
          ..close();
        canvas.drawPath(p, Paint()..color = Palette.ink);
      case BuddyMood.idle || BuddyMood.talking:
        canvas.drawArc(Rect.fromCenter(center: c, width: r * 0.36, height: r * 0.26), 0.25, math.pi - 0.5, false, stroke);
    }
  }

  void _thinkingDots(Canvas canvas, Offset at, double r) {
    for (var i = 0; i < 3; i++) {
      final phase = (loop + i * 0.18) % 1.0;
      final lift = math.sin(phase * math.pi * 2).clamp(0.0, 1.0) * r * 0.12;
      canvas.drawCircle(
        at + Offset(i * r * 0.2, -lift - i * r * 0.1),
        r * (0.055 + i * 0.02),
        Paint()..color = Colors.white.withValues(alpha: 0.95),
      );
    }
  }

  void _zzz(Canvas canvas, Offset at, double r) {
    for (var i = 0; i < 3; i++) {
      final t = (loop + i / 3) % 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: r * (0.16 + t * 0.14),
            color: Palette.ink.withValues(alpha: (1 - t) * 0.6),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at + Offset(t * r * 0.3, -t * r * 0.6));
    }
  }

  @override
  bool shouldRepaint(covariant _BuddyPainter o) => true;
}

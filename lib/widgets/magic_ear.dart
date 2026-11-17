import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// LA OREJITA. Mantener pulsado = escuchar. Soltar = enviar.
/// Arrastrar el dedo fuera y soltar = "me he equivocado" (cancela).
class MagicEar extends StatefulWidget {
  const MagicEar({
    super.key,
    required this.size,
    required this.listening,
    required this.level,
    required this.onDown,
    required this.onUp,
    this.enabled = true,
  });

  final double size;
  final bool listening;
  final ValueNotifier<double> level; // 0..1, volumen de la voz
  final VoidCallback onDown;
  final void Function({required bool cancelled}) onUp;
  final bool enabled;

  @override
  State<MagicEar> createState() => _MagicEarState();
}

class _MagicEarState extends State<MagicEar> with TickerProviderStateMixin {
  late final AnimationController _waves =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  late final AnimationController _wiggle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final AnimationController _invite =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
  bool _pressed = false;
  bool _outside = false;

  @override
  void didUpdateWidget(covariant MagicEar old) {
    super.didUpdateWidget(old);
    if (widget.listening && !old.listening) {
      _wiggle.repeat(reverse: true);
    } else if (!widget.listening && old.listening) {
      _wiggle.animateTo(0);
    }
  }

  @override
  void dispose() {
    _waves.dispose();
    _wiggle.dispose();
    _invite.dispose();
    super.dispose();
  }

  bool _inside(Offset local) {
    final c = Offset(widget.size / 2, widget.size / 2);
    return (local - c).distance < widget.size * 0.75; // margen generoso para deditos
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      button: true,
      label: 'Orejita: mantén pulsado para hablar',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) {
          if (!widget.enabled) return;
          setState(() {
            _pressed = true;
            _outside = false;
          });
          widget.onDown();
        },
        onPointerMove: (e) {
          if (!_pressed) return;
          final out = !_inside(e.localPosition);
          if (out != _outside) setState(() => _outside = out);
        },
        onPointerUp: (e) {
          if (!_pressed) return;
          final cancelled = !_inside(e.localPosition);
          setState(() => _pressed = false);
          widget.onUp(cancelled: cancelled);
        },
        onPointerCancel: (_) {
          if (!_pressed) return;
          setState(() => _pressed = false);
          widget.onUp(cancelled: true);
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([_waves, _wiggle, _invite, widget.level]),
          builder: (context, _) {
            final listening = widget.listening;
            final lvl = widget.level.value;
            final idleBob = listening ? 0.0 : Curves.easeInOut.transform(_invite.value) * 0.06;
            final rot = (listening ? (_wiggle.value - 0.5) * 0.22 : idleBob - 0.03);
            final scale = (_pressed ? 1.12 : 1.0) + lvl * 0.10;
            return SizedBox(
              width: s * 1.5,
              height: s * 1.5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (listening)
                    CustomPaint(
                      size: Size(s * 1.5, s * 1.5),
                      painter: _WavesPainter(_waves.value, lvl, faded: _outside),
                    ),
                  Transform.rotate(
                    angle: rot,
                    child: Transform.scale(
                      scale: scale,
                      child: Opacity(
                        opacity: widget.enabled ? (_outside ? 0.45 : 1) : 0.5,
                        child: CustomPaint(size: Size(s * 0.8, s), painter: _EarPainter()),
                      ),
                    ),
                  ),
                  if (_pressed && _outside)
                    Icon(Icons.close_rounded, size: s * 0.5, color: Palette.stop),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final outer = Path()
      ..moveTo(w * 0.30, h * 0.95)
      ..cubicTo(w * 0.05, h * 0.90, -w * 0.02, h * 0.55, w * 0.06, h * 0.32)
      ..cubicTo(w * 0.16, h * 0.02, w * 0.70, -h * 0.04, w * 0.92, h * 0.22)
      ..cubicTo(w * 1.06, h * 0.36, w * 1.0, h * 0.60, w * 0.80, h * 0.70)
      ..cubicTo(w * 0.62, h * 0.78, w * 0.66, h * 0.98, w * 0.30, h * 0.95)
      ..close();
    canvas.drawPath(
      outer.shift(const Offset(0, 5)),
      Paint()
        ..color = Palette.ink.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.ear, Palette.earShade],
        ).createShader(Offset.zero & size),
    );
    final inner = Path()
      ..moveTo(w * 0.36, h * 0.80)
      ..cubicTo(w * 0.18, h * 0.70, w * 0.16, h * 0.42, w * 0.26, h * 0.28)
      ..cubicTo(w * 0.38, h * 0.12, w * 0.70, h * 0.14, w * 0.76, h * 0.32)
      ..cubicTo(w * 0.80, h * 0.46, w * 0.64, h * 0.52, w * 0.56, h * 0.58)
      ..cubicTo(w * 0.48, h * 0.64, w * 0.52, h * 0.78, w * 0.36, h * 0.80)
      ..close();
    canvas.drawPath(inner, Paint()..color = Palette.earInner);
    final stroke = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(outer, stroke);
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.34, h * 0.40)
        ..quadraticBezierTo(w * 0.48, h * 0.30, w * 0.58, h * 0.40),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ondas de sonido que salen de la oreja (más grandes cuanto más fuerte se habla).
class _WavesPainter extends CustomPainter {
  _WavesPainter(this.t, this.level, {required this.faded});
  final double t, level;
  final bool faded;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.width / 2;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1.0;
      final r = maxR * (0.45 + p * (0.45 + level * 0.15));
      final alpha = (1 - p) * (faded ? 0.25 : 0.7);
      final paint = Paint()
        ..color = Palette.earShade.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 + level * 6
        ..strokeCap = StrokeCap.round;
      // Arcos a ambos lados (como "ondas de sonido").
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 4, math.pi / 2, false, paint);
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), math.pi * 3 / 4, math.pi / 2, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavesPainter o) => true;
}

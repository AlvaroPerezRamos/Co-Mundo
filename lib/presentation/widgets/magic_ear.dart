// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: La oreja del personaje: el control para preguntar con la voz.

/// La oreja del personaje: el control para preguntar con la voz.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Oreja: mantener pulsada para hablar y soltar para enviar.
///
/// Arrastrar el dedo fuera y soltar significa «me he equivocado» y cancela.
class MagicEar extends StatefulWidget {
  /// Crea la oreja.
  const MagicEar({
    super.key,
    required this.size,
    required this.isListening,
    required this.inputLevel,
    required this.onPressed,
    required this.onReleased,
    this.enabled = true,
  });

  /// Tamaño de referencia en píxeles lógicos.
  final double size;

  /// Si la app está escuchando (anima las ondas).
  final bool isListening;

  /// Volumen de la voz entre 0 y 1.
  final ValueListenable<double> inputLevel;

  /// El niño pone el dedo en la oreja.
  final VoidCallback onPressed;

  /// El niño levanta el dedo; `cancelled` indica que lo arrastró fuera.
  final void Function({required bool cancelled}) onReleased;

  /// Si la oreja responde a los toques.
  final bool enabled;

  @override
  State<MagicEar> createState() => _MagicEarState();
}

class _MagicEarState extends State<MagicEar> with TickerProviderStateMixin {
  /// Radio de tolerancia, relativo al tamaño, para considerar que el dedo
  /// sigue dentro: es generoso porque los dedos de los niños se mueven mucho.
  static const double _insideToleranceFactor = 0.75;

  late final AnimationController _waves = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
    ..repeat();
  late final AnimationController _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  late final AnimationController _invitation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);
  bool _isPressed = false;
  bool _fingerOutside = false;

  @override
  void didUpdateWidget(covariant MagicEar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening && !oldWidget.isListening) {
      _wiggle.repeat(reverse: true);
    } else if (!widget.isListening && oldWidget.isListening) {
      _wiggle.animateTo(0);
    }
  }

  @override
  void dispose() {
    _waves.dispose();
    _wiggle.dispose();
    _invitation.dispose();
    super.dispose();
  }

  bool _isInside(Offset localPosition) {
    final center = Offset(widget.size / 2, widget.size / 2);
    return (localPosition - center).distance < widget.size * _insideToleranceFactor;
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    setState(() {
      _isPressed = true;
      _fingerOutside = false;
    });
    widget.onPressed();
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (!_isPressed) return;
    final outside = !_isInside(event.localPosition);
    if (outside != _fingerOutside) setState(() => _fingerOutside = outside);
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (!_isPressed) return;
    final cancelled = !_isInside(event.localPosition);
    setState(() => _isPressed = false);
    widget.onReleased(cancelled: cancelled);
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (!_isPressed) return;
    setState(() => _isPressed = false);
    widget.onReleased(cancelled: true);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).semanticsEar,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _handlePointerDown,
        onPointerMove: _handlePointerMove,
        onPointerUp: _handlePointerUp,
        onPointerCancel: _handlePointerCancel,
        child: AnimatedBuilder(
          animation: Listenable.merge([_waves, _wiggle, _invitation, widget.inputLevel]),
          builder: (context, _) {
            final level = widget.inputLevel.value;
            final idleBob = widget.isListening ? 0.0 : Curves.easeInOut.transform(_invitation.value) * 0.06;
            final rotation = widget.isListening ? (_wiggle.value - 0.5) * 0.22 : idleBob - 0.03;
            final scale = (_isPressed ? 1.12 : 1.0) + level * 0.10;
            return SizedBox(
              width: size * 1.5,
              height: size * 1.5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (widget.isListening)
                    CustomPaint(
                      size: Size(size * 1.5, size * 1.5),
                      painter: _SoundWavesPainter(_waves.value, level, faded: _fingerOutside),
                    ),
                  Transform.rotate(
                    angle: rotation,
                    child: Transform.scale(
                      scale: scale,
                      child: Opacity(
                        opacity: widget.enabled ? (_fingerOutside ? 0.45 : 1) : 0.5,
                        child: CustomPaint(size: Size(size * 0.8, size), painter: _EarPainter()),
                      ),
                    ),
                  ),
                  if (_isPressed && _fingerOutside) Icon(Icons.close_rounded, size: size * 0.5, color: Palette.stop),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Dibuja la oreja.
class _EarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final outerShape = Path()
      ..moveTo(width * 0.30, height * 0.95)
      ..cubicTo(width * 0.05, height * 0.90, -width * 0.02, height * 0.55, width * 0.06, height * 0.32)
      ..cubicTo(width * 0.16, height * 0.02, width * 0.70, -height * 0.04, width * 0.92, height * 0.22)
      ..cubicTo(width * 1.06, height * 0.36, width * 1.0, height * 0.60, width * 0.80, height * 0.70)
      ..cubicTo(width * 0.62, height * 0.78, width * 0.66, height * 0.98, width * 0.30, height * 0.95)
      ..close();
    final innerShape = Path()
      ..moveTo(width * 0.36, height * 0.80)
      ..cubicTo(width * 0.18, height * 0.70, width * 0.16, height * 0.42, width * 0.26, height * 0.28)
      ..cubicTo(width * 0.38, height * 0.12, width * 0.70, height * 0.14, width * 0.76, height * 0.32)
      ..cubicTo(width * 0.80, height * 0.46, width * 0.64, height * 0.52, width * 0.56, height * 0.58)
      ..cubicTo(width * 0.48, height * 0.64, width * 0.52, height * 0.78, width * 0.36, height * 0.80)
      ..close();
    final outlinePaint = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.045
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawPath(
        outerShape.shift(const Offset(0, 5)),
        Paint()
          ..color = Palette.ink.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawPath(
        outerShape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Palette.ear, Palette.earShade],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(innerShape, Paint()..color = Palette.earInner)
      ..drawPath(outerShape, outlinePaint)
      ..drawPath(
        Path()
          ..moveTo(width * 0.34, height * 0.40)
          ..quadraticBezierTo(width * 0.48, height * 0.30, width * 0.58, height * 0.40),
        outlinePaint,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ondas de sonido que salen de la oreja; crecen cuanto más fuerte se habla.
class _SoundWavesPainter extends CustomPainter {
  _SoundWavesPainter(this.animationProgress, this.level, {required this.faded});

  final double animationProgress;
  final double level;
  final bool faded;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maximumRadius = size.width / 2;
    for (var waveIndex = 0; waveIndex < 3; waveIndex++) {
      final waveProgress = (animationProgress + waveIndex / 3) % 1.0;
      final waveRadius = maximumRadius * (0.45 + waveProgress * (0.45 + level * 0.15));
      final wavePaint = Paint()
        ..color = Palette.earShade.withValues(alpha: (1 - waveProgress) * (faded ? 0.25 : 0.7))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 + level * 6
        ..strokeCap = StrokeCap.round;
      final waveRect = Rect.fromCircle(center: center, radius: waveRadius);
      canvas
        ..drawArc(waveRect, -math.pi / 4, math.pi / 2, false, wavePaint)
        ..drawArc(waveRect, math.pi * 3 / 4, math.pi / 2, false, wavePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SoundWavesPainter oldDelegate) => true;
}

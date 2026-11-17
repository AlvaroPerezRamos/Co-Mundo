import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// EL OJITO. Cerrado es un botón; abierto, su pupila es el visor de la cámara.
class MagicEye extends StatefulWidget {
  const MagicEye({
    super.key,
    required this.open,
    required this.width,
    this.camera,
    this.countdown,
    this.onTap,
  });

  final bool open;
  final double width;
  final CameraController? camera;
  final int? countdown;
  final VoidCallback? onTap;

  @override
  State<MagicEye> createState() => _MagicEyeState();
}

class _MagicEyeState extends State<MagicEye> with TickerProviderStateMixin {
  late final AnimationController _lid = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    value: widget.open ? 1 : 0,
  );
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  late final AnimationController _press =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 110));

  @override
  void didUpdateWidget(covariant MagicEye old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) {
      widget.open
          ? _lid.animateTo(1, curve: Curves.easeOutBack)
          : _lid.animateTo(0, curve: Curves.easeIn, duration: const Duration(milliseconds: 280));
    }
  }

  @override
  void dispose() {
    _lid.dispose();
    _idle.dispose();
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w * 0.78;
    return Semantics(
      button: true,
      label: 'Ojito: hacer una foto',
      child: GestureDetector(
        onTapDown: (_) => _press.forward(),
        onTapCancel: () => _press.reverse(),
        onTapUp: (_) => _press.reverse(),
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_lid, _idle, _press]),
          builder: (context, _) {
            final lid = _lid.value.clamp(0.0, 1.0);
            // Cerrado, "respira" un poquito para invitar a pulsarlo.
            final wiggle = (1 - lid) * (Curves.easeInOut.transform(_idle.value) * 0.05);
            final scale = (1 + wiggle) * (1 - _press.value * 0.08);
            return Transform.scale(
              scale: scale,
              child: SizedBox(
                width: w,
                height: h,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Sombra.
                    Positioned.fill(
                      child: CustomPaint(painter: _AlmondShadow()),
                    ),
                    ClipPath(
                      clipper: _AlmondClipper(),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(color: Palette.eyeWhite),
                          // Iris + pupila (= visor de la cámara).
                          _Iris(size: h * 0.86, camera: lid > 0.3 ? widget.camera : null),
                          // Párpado: baja/sube tapando el ojo.
                          Positioned.fill(child: CustomPaint(painter: _LidPainter(lid))),
                        ],
                      ),
                    ),
                    // Contorno y pestañas.
                    Positioned.fill(child: CustomPaint(painter: _OutlinePainter(lid))),
                    if (widget.countdown != null)
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (c, a) => ScaleTransition(
                          scale: Tween(begin: 2.2, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
                          child: FadeTransition(opacity: a, child: c),
                        ),
                        child: Text(
                          '${widget.countdown}',
                          key: ValueKey(widget.countdown),
                          style: TextStyle(
                            fontSize: h * 0.42,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: const [Shadow(blurRadius: 18, color: Colors.black54)],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Iris extends StatelessWidget {
  const _Iris({required this.size, this.camera});
  final double size;
  final CameraController? camera;

  @override
  Widget build(BuildContext context) {
    final cam = camera;
    final ready = cam != null && cam.value.isInitialized;
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [Color(0xFF7CC6B4), Color(0xFF3E8F86)]),
      ),
      padding: EdgeInsets.all(size * (ready ? 0.05 : 0.22)),
      child: ClipOval(
        child: ready
            ? FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  // previewSize viene en horizontal; en vertical se invierte.
                  width: cam.value.previewSize?.height ?? size,
                  height: cam.value.previewSize?.width ?? size,
                  child: CameraPreview(cam),
                ),
              )
            : Container(
                color: Palette.ink,
                alignment: const Alignment(0.35, -0.35),
                child: FractionallySizedBox(
                  widthFactor: 0.3,
                  heightFactor: 0.3,
                  child: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                ),
              ),
      ),
    );
  }
}

Path _almond(Size s) {
  final w = s.width, h = s.height;
  return Path()
    ..moveTo(0, h / 2)
    ..cubicTo(w * 0.18, -h * 0.12, w * 0.82, -h * 0.12, w, h / 2)
    ..cubicTo(w * 0.82, h * 1.12, w * 0.18, h * 1.12, 0, h / 2)
    ..close();
}

class _AlmondClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _almond(size);
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _AlmondShadow extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _almond(size).shift(const Offset(0, 6)),
      Paint()
        ..color = Palette.ink.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Párpado superior: con lid=0 tapa todo el ojo; con lid=1 se recoge arriba.
class _LidPainter extends CustomPainter {
  _LidPainter(this.lid);
  final double lid;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Borde del párpado: curva que sube según se abre.
    final edgeY = h * (1.05 - lid * 1.05);
    final sag = h * 0.22 * (1 - lid * 0.6);
    final path = Path()
      ..moveTo(-4, -4)
      ..lineTo(w + 4, -4)
      ..lineTo(w + 4, edgeY - sag)
      ..quadraticBezierTo(w / 2, edgeY + sag, -4, edgeY - sag)
      ..close();
    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.eyeLid, Palette.eyeLidShade],
        ).createShader(rect),
    );
    if (lid < 0.15) {
      // Ojo cerrado: rayita sonriente en el centro.
      canvas.drawArc(
        Rect.fromCenter(center: Offset(w / 2, h * 0.5), width: w * 0.55, height: h * 0.3),
        0.15,
        math.pi - 0.3,
        false,
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * 0.05
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LidPainter o) => o.lid != lid;
}

class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.lid);
  final double lid;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_almond(size), stroke);
    // Pestañas: abajo si está cerrado, arriba si está abierto.
    final w = size.width, h = size.height;
    final up = lid > 0.5;
    for (var i = -1; i <= 1; i++) {
      final x = w / 2 + i * w * 0.22;
      final baseY = up ? h * 0.06 + (i.abs() * h * 0.06) : h * 0.62 + (i.abs() == 1 ? -h * 0.03 : 0);
      final dir = up ? -1.0 : 1.0;
      canvas.drawLine(
        Offset(x, baseY),
        Offset(x + i * w * 0.05, baseY + dir * h * 0.16),
        stroke..strokeWidth = h * 0.04,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OutlinePainter o) => (o.lid > 0.5) != (lid > 0.5);
}

/// Destello blanco al hacer la foto (se dispara cuando cambia [trigger]).
class FlashOverlay extends StatefulWidget {
  const FlashOverlay({super.key, required this.trigger});
  final int trigger;

  @override
  State<FlashOverlay> createState() => _FlashOverlayState();
}

class _FlashOverlayState extends State<FlashOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  @override
  void didUpdateWidget(covariant FlashOverlay old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final v = _c.isAnimating ? (1 - Curves.easeOut.transform(_c.value)) : 0.0;
          return Container(color: Colors.white.withValues(alpha: v * 0.95));
        },
      ),
    );
  }
}

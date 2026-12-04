// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: El ojo del personaje: botón cuando está cerrado y visor de la cámara cuando está abierto.

/// El ojo del personaje: botón cuando está cerrado y visor de la cámara cuando está abierto.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Ojo con forma de almendra. Cerrado es un botón; abierto, su pupila muestra
/// la vista previa de la cámara.
///
/// No depende del plugin de cámara: recibe la vista previa ya construida.
class MagicEye extends StatefulWidget {
  /// Crea el ojo.
  const MagicEye({
    super.key,
    required this.isOpen,
    required this.width,
    this.cameraPreview,
    this.countdown,
    this.onTap,
  });

  /// Si el párpado está abierto.
  final bool isOpen;

  /// Ancho del ojo en píxeles lógicos.
  final double width;

  /// Vista previa de la cámara, o `null` si no está lista.
  final Widget? cameraPreview;

  /// Número de la cuenta atrás que se muestra encima, si lo hay.
  final int? countdown;

  /// Acción al pulsar el ojo cerrado.
  final VoidCallback? onTap;

  @override
  State<MagicEye> createState() => _MagicEyeState();
}

class _MagicEyeState extends State<MagicEye> with TickerProviderStateMixin {
  late final AnimationController _eyelid = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    value: widget.isOpen ? 1 : 0,
  );
  late final AnimationController _idleBreathing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);
  late final AnimationController _pressDepth = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
  );

  @override
  void didUpdateWidget(covariant MagicEye oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen == oldWidget.isOpen) return;
    if (widget.isOpen) {
      _eyelid.animateTo(1, curve: Curves.easeOutBack);
    } else {
      _eyelid.animateTo(0, curve: Curves.easeIn, duration: const Duration(milliseconds: 280));
    }
  }

  @override
  void dispose() {
    _eyelid.dispose();
    _idleBreathing.dispose();
    _pressDepth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final height = width * 0.78;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).semanticsEye,
      child: GestureDetector(
        onTapDown: (_) => _pressDepth.forward(),
        onTapCancel: () => _pressDepth.reverse(),
        onTapUp: (_) => _pressDepth.reverse(),
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_eyelid, _idleBreathing, _pressDepth]),
          builder: (context, _) {
            final eyelidOpenness = _eyelid.value.clamp(0.0, 1.0);
            // Cerrado, «respira» un poco para invitar a pulsarlo.
            final idleWiggle = (1 - eyelidOpenness) * (Curves.easeInOut.transform(_idleBreathing.value) * 0.05);
            final scale = (1 + idleWiggle) * (1 - _pressDepth.value * 0.08);
            return Transform.scale(
              scale: scale,
              child: SizedBox(
                width: width,
                height: height,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _AlmondShadowPainter())),
                    ClipPath(
                      clipper: _AlmondClipper(),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(color: Palette.eyeWhite),
                          _Iris(size: height * 0.86, cameraPreview: eyelidOpenness > 0.3 ? widget.cameraPreview : null),
                          Positioned.fill(child: CustomPaint(painter: _EyelidPainter(eyelidOpenness))),
                        ],
                      ),
                    ),
                    Positioned.fill(child: CustomPaint(painter: _EyeOutlinePainter(eyelidOpenness))),
                    if (widget.countdown != null) _CountdownNumber(number: widget.countdown!, fontSize: height * 0.42),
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

/// Número grande de la cuenta atrás, que entra con un pequeño rebote.
class _CountdownNumber extends StatelessWidget {
  const _CountdownNumber({required this.number, required this.fontSize});

  final int number;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: Tween(begin: 2.2, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: Text(
        '$number',
        key: ValueKey(number),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          shadows: const [Shadow(blurRadius: 18, color: Colors.black54)],
        ),
      ),
    );
  }
}

/// Iris del ojo; cuando la cámara está lista, su pupila es la vista previa.
class _Iris extends StatelessWidget {
  const _Iris({required this.size, this.cameraPreview});

  final double size;
  final Widget? cameraPreview;

  @override
  Widget build(BuildContext context) {
    final preview = cameraPreview;
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [Color(0xFF7CC6B4), Color(0xFF3E8F86)]),
      ),
      padding: EdgeInsets.all(size * (preview != null ? 0.05 : 0.22)),
      child: ClipOval(
        child:
            preview ??
            Container(
              color: Palette.ink,
              alignment: const Alignment(0.35, -0.35),
              child: FractionallySizedBox(
                widthFactor: 0.3,
                heightFactor: 0.3,
                child: Container(
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                ),
              ),
            ),
      ),
    );
  }
}

/// Contorno de almendra del ojo.
Path _almondPath(Size size) {
  final width = size.width;
  final height = size.height;
  return Path()
    ..moveTo(0, height / 2)
    ..cubicTo(width * 0.18, -height * 0.12, width * 0.82, -height * 0.12, width, height / 2)
    ..cubicTo(width * 0.82, height * 1.12, width * 0.18, height * 1.12, 0, height / 2)
    ..close();
}

class _AlmondClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _almondPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _AlmondShadowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _almondPath(size).shift(const Offset(0, 6)),
      Paint()
        ..color = Palette.ink.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Párpado superior: con apertura 0 tapa todo el ojo; con 1 se recoge arriba.
class _EyelidPainter extends CustomPainter {
  _EyelidPainter(this.openness);

  final double openness;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    // Borde del párpado: una curva que sube a medida que se abre.
    final edgeY = height * (1.05 - openness * 1.05);
    final edgeSag = height * 0.22 * (1 - openness * 0.6);
    final eyelidShape = Path()
      ..moveTo(-4, -4)
      ..lineTo(width + 4, -4)
      ..lineTo(width + 4, edgeY - edgeSag)
      ..quadraticBezierTo(width / 2, edgeY + edgeSag, -4, edgeY - edgeSag)
      ..close();
    canvas.drawPath(
      eyelidShape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.eyelid, Palette.eyelidShade],
        ).createShader(Offset.zero & size),
    );
    if (openness < 0.15) {
      // Ojo cerrado: rayita sonriente en el centro.
      canvas.drawArc(
        Rect.fromCenter(center: Offset(width / 2, height * 0.5), width: width * 0.55, height: height * 0.3),
        0.15,
        math.pi - 0.3,
        false,
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = height * 0.05
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EyelidPainter oldDelegate) => oldDelegate.openness != openness;
}

/// Contorno y pestañas: abajo con el ojo cerrado y arriba con el ojo abierto.
class _EyeOutlinePainter extends CustomPainter {
  _EyeOutlinePainter(this.openness);

  final double openness;

  bool get _lashesUp => openness > 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    final outlinePaint = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_almondPath(size), outlinePaint);

    final width = size.width;
    final height = size.height;
    final lashPaint = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = height * 0.04
      ..strokeCap = StrokeCap.round;
    for (var lashIndex = -1; lashIndex <= 1; lashIndex++) {
      final lashX = width / 2 + lashIndex * width * 0.22;
      final lashBaseY = _lashesUp
          ? height * 0.06 + (lashIndex.abs() * height * 0.06)
          : height * 0.62 + (lashIndex.abs() == 1 ? -height * 0.03 : 0);
      final lashDirection = _lashesUp ? -1.0 : 1.0;
      canvas.drawLine(
        Offset(lashX, lashBaseY),
        Offset(lashX + lashIndex * width * 0.05, lashBaseY + lashDirection * height * 0.16),
        lashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EyeOutlinePainter oldDelegate) => oldDelegate._lashesUp != _lashesUp;
}

/// Destello blanco al hacer la foto; se dispara cada vez que cambia [trigger].
class FlashOverlay extends StatefulWidget {
  /// Crea el destello.
  const FlashOverlay({super.key, required this.trigger});

  /// Contador de fotos: cada cambio provoca un destello.
  final int trigger;

  @override
  State<FlashOverlay> createState() => _FlashOverlayState();
}

class _FlashOverlayState extends State<FlashOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  @override
  void didUpdateWidget(covariant FlashOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) _flash.forward(from: 0);
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _flash,
        builder: (_, _) {
          final opacity = _flash.isAnimating ? (1 - Curves.easeOut.transform(_flash.value)) : 0.0;
          return Container(color: Colors.white.withValues(alpha: opacity * 0.95));
        },
      ),
    );
  }
}

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Burbuja grande de diálogo con tipografía redondeada. Muestra el texto
/// en streaming y se desplaza sola hasta el final.
class SpeechBubble extends StatefulWidget {
  const SpeechBubble({super.key, required this.text, this.thinking = false, this.maxHeight = 220});
  final String text;
  final bool thinking;
  final double maxHeight;

  @override
  State<SpeechBubble> createState() => _SpeechBubbleState();
}

class _SpeechBubbleState extends State<SpeechBubble> with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final AnimationController _dots =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void didUpdateWidget(covariant SpeechBubble old) {
    super.didUpdateWidget(old);
    if (widget.text != old.text) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.thinking || widget.text.isNotEmpty;
    return AnimatedScale(
      scale: visible ? 1 : 0.6,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: CustomPaint(
          painter: _BubblePainter(),
          child: Container(
            constraints: BoxConstraints(maxHeight: widget.maxHeight, minHeight: 64, minWidth: 120),
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
            child: widget.thinking && widget.text.isEmpty
                ? AnimatedBuilder(
                    animation: _dots,
                    builder: (_, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (i) {
                        final p = math.sin(((_dots.value + i * 0.2) % 1.0) * math.pi);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Transform.translate(
                            offset: Offset(0, -p * 10),
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: Palette.ear.withValues(alpha: 0.5 + p * 0.5),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  )
                : SingleChildScrollView(
                    controller: _scroll,
                    child: Text(
                      widget.text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: Palette.ink,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height - 14),
      const Radius.circular(30),
    );
    final tail = Path()
      ..moveTo(size.width / 2 - 16, size.height - 16)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width / 2 + 16, size.height - 16)
      ..close();
    final shape = Path()
      ..addRRect(body)
      ..addPath(tail, Offset.zero);
    canvas.drawPath(
      shape.shift(const Offset(0, 4)),
      Paint()
        ..color = Palette.ink.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(shape, Paint()..color = Palette.bubble);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// El "recuerdo": la foto flotando dentro de una pompa de jabón.
class MemoryBubble extends StatefulWidget {
  const MemoryBubble({super.key, required this.photo, this.size = 120, this.onTap});
  final Uint8List photo;
  final double size;
  final VoidCallback? onTap;

  @override
  State<MemoryBubble> createState() => _MemoryBubbleState();
}

class _MemoryBubbleState extends State<MemoryBubble> with TickerProviderStateMixin {
  late final AnimationController _float =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))..repeat(reverse: true);
  late final AnimationController _pop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();

  @override
  void didUpdateWidget(covariant MemoryBubble old) {
    super.didUpdateWidget(old);
    if (!identical(old.photo, widget.photo)) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _float.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_float, _pop]),
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -Curves.easeInOut.transform(_float.value) * 8),
          child: Transform.scale(scale: Curves.elasticOut.transform(_pop.value), child: child),
        ),
        child: Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 5),
            boxShadow: [BoxShadow(color: Palette.ink.withValues(alpha: 0.18), blurRadius: 14, offset: const Offset(0, 6))],
          ),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(widget.photo, fit: BoxFit.cover, gaplessPlayback: true),
                // Reflejo de pompa.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.45, -0.5),
                      radius: 0.9,
                      colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0.0)],
                      stops: const [0, 0.45],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mano "¡para!" para interrumpir al personaje.
class HushButton extends StatelessWidget {
  const HushButton({super.key, required this.onTap, this.size = 76});
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Parar',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Palette.stop,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [BoxShadow(color: Palette.ink.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Icon(Icons.back_hand_rounded, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
  }
}

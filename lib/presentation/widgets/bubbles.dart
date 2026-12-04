// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Burbuja de diálogo, recuerdo de la foto y botón de parar.

/// Burbuja de diálogo, recuerdo de la foto y botón de parar.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Burbuja de diálogo con letra grande y redondeada.
///
/// Muestra el texto en streaming anclado al final: lo último que dice el
/// personaje siempre se ve, aunque la burbuja cambie de tamaño (por ejemplo,
/// cuando aparece un diagrama a mitad de respuesta y la deja más baja). Si el
/// texto no cabe, el borde superior se difumina para que se vea que hay más
/// texto arriba en lugar de cortar las letras. Mientras el personaje piensa
/// sin texto todavía, muestra tres puntos animados.
class SpeechBubble extends StatefulWidget {
  /// Crea la burbuja.
  const SpeechBubble({super.key, required this.text, this.isThinking = false, this.maxHeight = 220});

  /// Texto que se muestra.
  final String text;

  /// Si el personaje está pensando.
  final bool isThinking;

  /// Altura máxima antes de desplazar el texto; `double.infinity` deja que
  /// la limite el espacio que le da su contenedor.
  final double maxHeight;

  @override
  State<SpeechBubble> createState() => _SpeechBubbleState();
}

class _SpeechBubbleState extends State<SpeechBubble> with SingleTickerProviderStateMixin {
  /// Altura de la zona difuminada cuando hay texto oculto arriba.
  static const double _topFadeHeight = 28;

  final ScrollController _scrollController = ScrollController();

  /// Si hay texto oculto por encima del que se ve.
  bool _textHiddenAbove = false;
  late final AnimationController _thinkingDots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  /// Actualiza el difuminado con las medidas del desplazamiento.
  ///
  /// El desplazamiento está invertido (el final del texto está en la posición
  /// 0), así que lo que queda oculto arriba es `extentAfter`.
  bool _updateTextHiddenAbove(ScrollMetrics metrics) {
    final textHiddenAbove = metrics.extentAfter > 0;
    if (textHiddenAbove != _textHiddenAbove) setState(() => _textHiddenAbove = textHiddenAbove);
    return false;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _thinkingDots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isVisible = widget.isThinking || widget.text.isNotEmpty;
    final showDots = widget.isThinking && widget.text.isEmpty;
    return AnimatedScale(
      scale: isVisible ? 1 : 0.6,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: isVisible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: CustomPaint(
          painter: _BubblePainter(),
          child: Container(
            constraints: BoxConstraints(maxHeight: widget.maxHeight, minHeight: 64, minWidth: 120),
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
            child: showDots ? _buildThinkingDots() : _buildText(),
          ),
        ),
      ),
    );
  }

  Widget _buildThinkingDots() {
    return AnimatedBuilder(
      animation: _thinkingDots,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (dotIndex) {
          final lift = math.sin(((_thinkingDots.value + dotIndex * 0.2) % 1.0) * math.pi);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Transform.translate(
              offset: Offset(0, -lift * 10),
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: Palette.ear.withValues(alpha: 0.5 + lift * 0.5),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildText() {
    // El ShaderMask está siempre en el árbol (sin difuminar si no hace falta)
    // para que el desplazamiento no se reinicie al aparecer o desaparecer.
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_textHiddenAbove ? Colors.transparent : Colors.black, Colors.black],
        stops: [0, bounds.height == 0 ? 0 : (_topFadeHeight / bounds.height).clamp(0.0, 1.0)],
      ).createShader(bounds),
      // Avisa tanto al desplazarse el niño como al cambiar el tamaño del texto o de la burbuja.
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) => _updateTextHiddenAbove(notification.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) => _updateTextHiddenAbove(notification.metrics),
          child: SingleChildScrollView(
            controller: _scrollController,
            // Invertido: la posición 0 es el final del texto, que queda siempre a la vista.
            reverse: true,
            child: Text(
              widget.text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, height: 1.3, fontWeight: FontWeight.w700, color: Palette.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// Forma de la burbuja con su colita hacia el personaje.
class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bubbleBody = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height - 14),
      const Radius.circular(30),
    );
    final tail = Path()
      ..moveTo(size.width / 2 - 16, size.height - 16)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width / 2 + 16, size.height - 16)
      ..close();
    final bubbleShape = Path()
      ..addRRect(bubbleBody)
      ..addPath(tail, Offset.zero);
    canvas
      ..drawPath(
        bubbleShape.shift(const Offset(0, 4)),
        Paint()
          ..color = Palette.ink.withValues(alpha: 0.12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawPath(bubbleShape, Paint()..color = Palette.bubble);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// La foto actual flotando dentro de una pompa de jabón.
class MemoryBubble extends StatefulWidget {
  /// Crea la pompa con la [photo] indicada.
  const MemoryBubble({super.key, required this.photo, this.size = 120});

  /// Foto en JPEG.
  final Uint8List photo;

  /// Diámetro de la pompa.
  final double size;

  @override
  State<MemoryBubble> createState() => _MemoryBubbleState();
}

class _MemoryBubbleState extends State<MemoryBubble> with TickerProviderStateMixin {
  late final AnimationController _floating = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  )..repeat(reverse: true);
  late final AnimationController _popIn = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..forward();

  @override
  void didUpdateWidget(covariant MemoryBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.photo, widget.photo)) _popIn.forward(from: 0);
  }

  @override
  void dispose() {
    _floating.dispose();
    _popIn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final diameter = widget.size;
    return AnimatedBuilder(
      animation: Listenable.merge([_floating, _popIn]),
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -Curves.easeInOut.transform(_floating.value) * 8),
        child: Transform.scale(scale: Curves.elasticOut.transform(_popIn.value), child: child),
      ),
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 5),
          boxShadow: [
            BoxShadow(color: Palette.ink.withValues(alpha: 0.18), blurRadius: 14, offset: const Offset(0, 6)),
          ],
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
    );
  }
}

/// Mano roja de «¡para!» para interrumpir al personaje.
class HushButton extends StatelessWidget {
  /// Crea el botón.
  const HushButton({super.key, required this.onTap, this.size = 76});

  /// Acción al pulsar.
  final VoidCallback onTap;

  /// Diámetro del botón.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).semanticsStop,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Palette.stop,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [
              BoxShadow(color: Palette.ink.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Icon(Icons.back_hand_rounded, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
  }
}

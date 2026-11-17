
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// Acceso escondido a la zona de padres: mantener pulsado 3 segundos.
/// Un toque normal no hace nada (los peques no entran por accidente).
class ParentGate extends StatefulWidget {
  const ParentGate({super.key, required this.onUnlocked, this.size = 44});
  final VoidCallback onUnlocked;
  final double size;

  @override
  State<ParentGate> createState() => _ParentGateState();
}

class _ParentGateState extends State<ParentGate> with SingleTickerProviderStateMixin {
  static const _hold = Duration(seconds: 3);
  late final AnimationController _c = AnimationController(vsync: this, duration: _hold)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        HapticFeedback.heavyImpact();
        _c.value = 0;
        widget.onUnlocked();
      }
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _c.forward(from: 0),
      onPointerUp: (_) => _c.reverse(),
      onPointerCancel: (_) => _c.reverse(),
      child: SizedBox(
        width: widget.size + 16,
        height: widget.size + 16,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Stack(
            alignment: Alignment.center,
            children: [
              if (_c.value > 0)
                SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: CircularProgressIndicator(
                    value: _c.value,
                    strokeWidth: 4,
                    color: Palette.ink.withValues(alpha: 0.5),
                  ),
                ),
              Icon(Icons.wb_sunny_rounded, size: widget.size * 0.6, color: const Color(0xFFFFD36E).withValues(alpha: 0.9)),
            ],
          ),
        ),
      ),
    );
  }
}

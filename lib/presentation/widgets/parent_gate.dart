// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Acceso escondido a la zona de padres.

/// Acceso escondido a la zona de padres.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Icono de sol que abre la zona de padres al mantenerlo pulsado 3 segundos.
///
/// Un toque normal no hace nada, para que los niños no entren por accidente.
class ParentGate extends StatefulWidget {
  /// Crea el acceso.
  const ParentGate({super.key, required this.onUnlocked, this.size = 44});

  /// Acción al completar la pulsación larga.
  final VoidCallback onUnlocked;

  /// Tamaño del icono.
  final double size;

  @override
  State<ParentGate> createState() => _ParentGateState();
}

class _ParentGateState extends State<ParentGate> with SingleTickerProviderStateMixin {
  static const Duration _requiredHold = Duration(seconds: 3);

  late final AnimationController _holdProgress = AnimationController(vsync: this, duration: _requiredHold)
    ..addStatusListener(_handleHoldStatus);

  void _handleHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    HapticFeedback.heavyImpact();
    _holdProgress.value = 0;
    widget.onUnlocked();
  }

  @override
  void dispose() {
    _holdProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).semanticsParentGate,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _holdProgress.forward(from: 0),
        onPointerUp: (_) => _holdProgress.reverse(),
        onPointerCancel: (_) => _holdProgress.reverse(),
        child: SizedBox(
          width: widget.size + 16,
          height: widget.size + 16,
          child: AnimatedBuilder(
            animation: _holdProgress,
            builder: (_, _) => Stack(
              alignment: Alignment.center,
              children: [
                if (_holdProgress.value > 0)
                  SizedBox(
                    width: widget.size,
                    height: widget.size,
                    child: CircularProgressIndicator(
                      value: _holdProgress.value,
                      strokeWidth: 4,
                      color: Palette.ink.withValues(alpha: 0.5),
                    ),
                  ),
                Icon(
                  Icons.wb_sunny_rounded,
                  size: widget.size * 0.6,
                  color: const Color(0xFFFFD36E).withValues(alpha: 0.9),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

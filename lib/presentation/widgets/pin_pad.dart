// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Teclado numérico para escribir el PIN de la zona de padres.

/// Teclado numérico para escribir el PIN de la zona de padres.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/security/parent_pin.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Puntos que indican cuántas cifras se han escrito y teclado de 0 a 9.
///
/// No muestra las cifras, solo los puntos. Al completar
/// [ParentPinRules.length] cifras llama a [onCompleted] y se vacía solo, para
/// que la pantalla decida qué hacer con el PIN sin tener que limpiarlo.
class PinPad extends StatefulWidget {
  /// Crea el teclado.
  const PinPad({super.key, required this.onCompleted, this.enabled = true});

  /// Recibe el PIN completo.
  final ValueChanged<String> onCompleted;

  /// Si se pueden pulsar las teclas (no, por ejemplo, durante un bloqueo).
  final bool enabled;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  static const double _keySize = 72;
  static const double _dotSize = 18;
  static const List<List<int?>> _keyRows = [
    [1, 2, 3],
    [4, 5, 6],
    [7, 8, 9],
    [null, 0, null],
  ];

  String _enteredDigits = '';

  void _addDigit(int digit) {
    if (!widget.enabled || _enteredDigits.length >= ParentPinRules.length) return;
    HapticFeedback.selectionClick();
    final updatedDigits = '$_enteredDigits$digit';
    if (updatedDigits.length < ParentPinRules.length) {
      setState(() => _enteredDigits = updatedDigits);
      return;
    }
    setState(() => _enteredDigits = '');
    widget.onCompleted(updatedDigits);
  }

  void _removeLastDigit() {
    if (!widget.enabled || _enteredDigits.isEmpty) return;
    setState(() => _enteredDigits = _enteredDigits.substring(0, _enteredDigits.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          label: l10n.semanticsPinDigits(_enteredDigits.length, ParentPinRules.length),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var position = 0; position < ParentPinRules.length; position++)
                Container(
                  width: _dotSize,
                  height: _dotSize,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: position < _enteredDigits.length ? Palette.ink : Colors.transparent,
                    border: Border.all(color: Palette.ink, width: 2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        for (final keyRow in _keyRows)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (columnIndex, digit) in keyRow.indexed)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: switch ((digit, columnIndex)) {
                    (final int keyDigit, _) => _PinKey(
                      size: _keySize,
                      onPressed: widget.enabled ? () => _addDigit(keyDigit) : null,
                      child: Text('$keyDigit', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                    ),
                    // La última columna de la fila del 0 es la tecla de borrar.
                    (null, final lastColumn) when lastColumn == keyRow.length - 1 => _PinKey(
                      size: _keySize,
                      semanticsLabel: l10n.semanticsDeleteDigit,
                      onPressed: widget.enabled ? _removeLastDigit : null,
                      child: const Icon(Icons.backspace_outlined),
                    ),
                    _ => const SizedBox.square(dimension: _keySize),
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.size, required this.onPressed, required this.child, this.semanticsLabel});

  final double size;
  final VoidCallback? onPressed;
  final Widget child;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: SizedBox.square(
        dimension: size,
        child: Material(
          color: onPressed == null ? Palette.sky.withValues(alpha: 0.5) : Palette.sky,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

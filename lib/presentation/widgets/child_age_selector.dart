// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Selector de la edad del niño.

/// Selector de la edad del niño.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/child_age.dart';
import '../../l10n/app_localizations.dart';

/// Fila de botones con las edades de [ChildAge.minimum] a [ChildAge.maximum].
///
/// Se usa en la configuración inicial y en la zona de padres.
class ChildAgeSelector extends StatelessWidget {
  /// Crea el selector.
  const ChildAgeSelector({super.key, required this.selectedAge, required this.onSelected});

  /// Edad marcada, o `null` si aún no se ha elegido ninguna.
  final int? selectedAge;

  /// Recibe la edad elegida.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final age in ChildAge.selectable)
          Semantics(
            label: l10n.semanticsChildAge(age),
            excludeSemantics: true,
            selected: age == selectedAge,
            button: true,
            child: ChoiceChip(
              label: Text('$age', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              selected: age == selectedAge,
              selectedColor: Palette.eyelidShade,
              onSelected: (_) => onSelected(age),
            ),
          ),
      ],
    );
  }
}

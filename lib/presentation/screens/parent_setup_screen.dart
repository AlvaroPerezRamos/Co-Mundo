// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Configuración del adulto: edad del niño y PIN de la zona de padres.

/// Configuración del adulto: edad del niño y PIN de la zona de padres.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/security/parent_pin.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/parent_lock_controller.dart';
import '../../state/settings_controller.dart';
import '../widgets/child_age_selector.dart';
import '../widgets/pin_pad.dart';

/// Pasos de la configuración.
enum _SetupStep {
  /// Elegir la edad del niño.
  childAge,

  /// Escribir el PIN nuevo.
  createPin,

  /// Repetir el PIN para evitar erratas.
  confirmPin,
}

/// Pide la edad del niño y crea el PIN de la zona de padres.
///
/// Tiene dos usos:
/// - **Primera ejecución** ([askChildAge] `true`, sin [onFinished]): la app la
///   muestra hasta que hay edad y PIN; al guardarlos, `CoMundoApp` pasa sola a
///   la pantalla siguiente.
/// - **Cambiar o recuperar el PIN** ([askChildAge] `false`): al terminar llama a
///   [onFinished] para que quien la abrió decida adónde ir.
class ParentSetupScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const ParentSetupScreen({super.key, this.askChildAge = true, this.onFinished});

  /// Si se empieza preguntando la edad del niño.
  final bool askChildAge;

  /// Acción al guardar el PIN; recibe el contexto de esta pantalla.
  final void Function(BuildContext context)? onFinished;

  @override
  ConsumerState<ParentSetupScreen> createState() => _ParentSetupScreenState();
}

class _ParentSetupScreenState extends ConsumerState<ParentSetupScreen> {
  late _SetupStep _step = widget.askChildAge ? _SetupStep.childAge : _SetupStep.createPin;
  late int? _chosenAge = ref.read(settingsProvider).childAge;

  /// PIN escrito en el primer paso, pendiente de confirmar.
  String? _firstPin;

  /// Aviso de error del último intento (PIN obvio o que no coincide).
  String? _warning;

  bool _saving = false;

  Future<void> _confirmChildAge() async {
    final chosenAge = _chosenAge;
    if (chosenAge == null) return;
    await ref.read(settingsProvider.notifier).update((current) => current.copyWith(childAge: chosenAge));
    if (mounted) setState(() => _step = _SetupStep.createPin);
  }

  void _handleFirstPin(String pin) {
    final l10n = AppLocalizations.of(context);
    if (!ParentPinRules.isAcceptable(pin)) {
      setState(() => _warning = l10n.pinTooObvious);
      return;
    }
    setState(() {
      _firstPin = pin;
      _warning = null;
      _step = _SetupStep.confirmPin;
    });
  }

  Future<void> _handleConfirmationPin(String pin) async {
    final l10n = AppLocalizations.of(context);
    if (pin != _firstPin) {
      setState(() {
        _firstPin = null;
        _warning = l10n.pinMismatch;
        _step = _SetupStep.createPin;
      });
      return;
    }
    setState(() => _saving = true);
    await ref.read(parentLockProvider.notifier).createPin(pin);
    if (!mounted) return;
    widget.onFinished?.call(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, explanation) = switch (_step) {
      _SetupStep.childAge => (l10n.parentSetupAgeQuestion, l10n.parentSetupAgeHelp),
      _SetupStep.createPin => (l10n.pinCreateTitle, l10n.pinCreateHelp),
      _SetupStep.confirmPin => (l10n.pinConfirmTitle, l10n.pinConfirmHelp),
    };
    final isFirstRun = widget.onFinished == null;

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: isFirstRun ? null : AppBar(title: Text(l10n.parentsChangePinTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (isFirstRun) ...[
                  const Icon(Icons.family_restroom_rounded, size: 64, color: Palette.eyelidShade),
                  const SizedBox(height: 12),
                  Text(
                    l10n.parentSetupTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.parentSetupIntro, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17)),
                  const SizedBox(height: 24),
                ],
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(explanation, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.35)),
                const SizedBox(height: 20),
                if (_warning case final warning?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      warning,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Palette.stop, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                switch (_step) {
                  _SetupStep.childAge => Column(
                    children: [
                      ChildAgeSelector(selectedAge: _chosenAge, onSelected: (age) => setState(() => _chosenAge = age)),
                      const SizedBox(height: 24),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Palette.eyelidShade),
                        onPressed: _chosenAge == null ? null : _confirmChildAge,
                        child: Text(l10n.next),
                      ),
                    ],
                  ),
                  // La clave fuerza un teclado nuevo (vacío) al pasar de crear a confirmar.
                  _SetupStep.createPin => PinPad(
                    key: const ValueKey(_SetupStep.createPin),
                    enabled: !_saving,
                    onCompleted: _handleFirstPin,
                  ),
                  _SetupStep.confirmPin => PinPad(
                    key: const ValueKey(_SetupStep.confirmPin),
                    enabled: !_saving,
                    onCompleted: _handleConfirmationPin,
                  ),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

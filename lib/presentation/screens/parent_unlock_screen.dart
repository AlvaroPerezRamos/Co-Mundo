// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Entrada a la zona de padres con el PIN.

/// Entrada a la zona de padres con el PIN.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/security/parent_pin.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/parent_lock_controller.dart';
import '../widgets/pin_pad.dart';
import 'parent_setup_screen.dart';
import 'parents_screen.dart';

/// Pide el PIN y, si es correcto, se sustituye por la zona de padres.
///
/// Tras [ParentPinRules.maximumFailedAttempts] fallos bloquea el teclado y
/// muestra una cuenta atrás. «¿Has olvidado el PIN?» abre un reto para adultos
/// ([AdultChallenge]) que permite crear uno nuevo.
class ParentUnlockScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const ParentUnlockScreen({super.key});

  @override
  ConsumerState<ParentUnlockScreen> createState() => _ParentUnlockScreenState();
}

class _ParentUnlockScreenState extends ConsumerState<ParentUnlockScreen> {
  /// Refresca la cuenta atrás del bloqueo cada segundo.
  Timer? _lockCountdown;

  /// Aviso tras un PIN incorrecto.
  String? _warning;

  ParentLockController get _lockController => ref.read(parentLockProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Si se cerró la app durante un bloqueo, la cuenta atrás sigue al volver.
    _startCountdownIfLocked();
  }

  @override
  void dispose() {
    _lockCountdown?.cancel();
    super.dispose();
  }

  void _startCountdownIfLocked() {
    if (!ref.read(parentLockProvider).isLockedAt(_lockController.clock())) return;
    _lockCountdown?.cancel();
    _lockCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final stillLocked = ref.read(parentLockProvider).isLockedAt(_lockController.clock());
      if (!stillLocked) timer.cancel();
      setState(() {
        if (!stillLocked) _warning = null;
      });
    });
  }

  Future<void> _handlePin(String pin) async {
    final l10n = AppLocalizations.of(context);
    final outcome = await _lockController.verify(pin);
    if (!mounted) return;
    switch (outcome) {
      case PinCheckOutcome.accepted:
        await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const ParentsScreen()));
      case PinCheckOutcome.rejected:
        unawaited(HapticFeedback.heavyImpact());
        setState(() => _warning = l10n.pinWrong(ref.read(parentLockProvider).remainingAttempts));
      case PinCheckOutcome.locked:
        unawaited(HapticFeedback.heavyImpact());
        setState(() => _warning = null);
        _startCountdownIfLocked();
    }
  }

  Future<void> _recoverPin() async {
    final l10n = AppLocalizations.of(context);
    final solved = await showDialog<bool>(
      context: context,
      builder: (_) => _AdultChallengeDialog(challenge: AdultChallenge.random()),
    );
    if (!mounted || solved == null) return;
    if (!solved) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.pinChallengeWrong)));
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ParentSetupScreen(
          askChildAge: false,
          onFinished: (setupContext) =>
              Navigator.of(setupContext)
                  .pushReplacement(MaterialPageRoute<void>(builder: (_) => const ParentsScreen())),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lockState = ref.watch(parentLockProvider);
    final now = _lockController.clock();
    final lockEnd = lockState.lockedUntil;
    final isLocked = lockState.isLockedAt(now);
    // Se redondea hacia arriba para no mostrar «0 s» mientras sigue bloqueado.
    final secondsLeft = isLocked && lockEnd != null ? (lockEnd.difference(now).inMilliseconds / 1000).ceil() : 0;
    final statusText = isLocked ? l10n.pinLocked(secondsLeft) : _warning;

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        title: Text(l10n.parentsTitle, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.lock_rounded, size: 48, color: Palette.eyelidShade),
                const SizedBox(height: 12),
                Text(l10n.pinEnterTitle, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: statusText == null
                      ? null
                      : Text(
                          statusText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Palette.stop, fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                ),
                PinPad(enabled: !isLocked, onCompleted: _handlePin),
                const SizedBox(height: 16),
                TextButton(onPressed: _recoverPin, child: Text(l10n.pinForgot)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Diálogo con la multiplicación para adultos. Devuelve si se ha resuelto.
class _AdultChallengeDialog extends StatefulWidget {
  const _AdultChallengeDialog({required this.challenge});

  final AdultChallenge challenge;

  @override
  State<_AdultChallengeDialog> createState() => _AdultChallengeDialogState();
}

class _AdultChallengeDialogState extends State<_AdultChallengeDialog> {
  final TextEditingController _answerController = TextEditingController();

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, widget.challenge.isSolvedBy(_answerController.text));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.pinChallengeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.pinChallengeQuestion(widget.challenge.leftFactor, widget.challenge.rightFactor)),
          const SizedBox(height: 12),
          TextField(
            controller: _answerController,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: l10n.pinChallengeHint),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.check)),
      ],
    );
  }
}

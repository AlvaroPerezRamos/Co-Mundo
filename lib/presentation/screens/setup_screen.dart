// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Primera ejecución: pantalla para el adulto con la descarga del modelo.

/// Primera ejecución: pantalla para el adulto con la descarga del modelo.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/model_config.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/setup_controller.dart';

/// Explica al adulto qué se descarga y por qué, y muestra el progreso.
class SetupScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const SetupScreen({super.key});

  static const int _bytesPerGigabyte = 1024 * 1024 * 1024;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final setupState = ref.watch(setupProvider);
    final setupController = ref.read(setupProvider.notifier);
    final totalGigabytes = ModelConfig.downloadSizeBytes / _bytesPerGigabyte;
    final downloadedGigabytes = totalGigabytes * setupState.percent / 100;

    return Scaffold(
      backgroundColor: Palette.cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 12),
                const Icon(Icons.family_restroom_rounded, size: 64, color: Palette.eyelidShade),
                const SizedBox(height: 12),
                Text(
                  l10n.setupTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                _InformationRow(icon: Icons.download_rounded, text: l10n.setupModelDownload(ModelConfig.displayName)),
                _InformationRow(icon: Icons.wifi_rounded, text: l10n.setupWifiTip),
                _InformationRow(icon: Icons.lock_rounded, text: l10n.setupOfflineTip),
                _InformationRow(icon: Icons.wb_sunny_rounded, text: l10n.setupParentsTip),
                const SizedBox(height: 20),
                switch (setupState.stage) {
                  SetupStage.checking => const Center(child: CircularProgressIndicator()),
                  SetupStage.downloading => _DownloadProgress(
                    percent: setupState.percent,
                    downloadedGigabytes: downloadedGigabytes,
                    totalGigabytes: totalGigabytes,
                    onCancel: setupController.cancelDownload,
                  ),
                  SetupStage.failed || SetupStage.needsDownload => _DownloadPrompt(
                    isRetry: setupState.stage == SetupStage.failed,
                    onDownload: setupController.download,
                  ),
                  SetupStage.ready => const Center(
                    child: Icon(Icons.check_circle_rounded, size: 48, color: Palette.eyelidShade),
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

class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({
    required this.percent,
    required this.downloadedGigabytes,
    required this.totalGigabytes,
    required this.onCancel,
  });

  final int percent;
  final double downloadedGigabytes;
  final double totalGigabytes;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gigabytesFormat = NumberFormat('0.00', l10n.localeName);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            value: percent == 0 ? null : percent / 100,
            minHeight: 18,
            backgroundColor: Palette.skyDeep,
            color: Palette.eyelidShade,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          l10n.setupProgress(
            percent,
            gigabytesFormat.format(downloadedGigabytes),
            gigabytesFormat.format(totalGigabytes),
          ),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(l10n.setupBackgroundTip, textAlign: TextAlign.center),
        TextButton(onPressed: onCancel, child: Text(l10n.cancel)),
      ],
    );
  }
}

class _DownloadPrompt extends StatelessWidget {
  const _DownloadPrompt({required this.isRetry, required this.onDownload});

  /// Si la descarga anterior falló: se explica el fallo y se ofrece reintentar.
  final bool isRetry;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        if (isRetry)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l10n.setupDownloadFailed, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
          ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Palette.eyelidShade,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
            textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Nunito'),
          ),
          onPressed: onDownload,
          icon: const Icon(Icons.download_rounded),
          label: Text(isRetry ? l10n.setupRetry : l10n.setupDownload),
        ),
      ],
    );
  }
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Palette.earShade, size: 28),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 17, height: 1.35))),
        ],
      ),
    );
  }
}

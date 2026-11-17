import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../state/setup_controller.dart';

/// Primera ejecución — pantalla para el ADULTO: descarga del modelo.
class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(setupProvider);
    final ctrl = ref.read(setupProvider.notifier);
    final gb = ModelConfig.sizeBytes / (1024 * 1024 * 1024);
    final downloaded = gb * st.percent / 100;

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
                const Icon(Icons.family_restroom_rounded, size: 64, color: Palette.eyeLidShade),
                const SizedBox(height: 12),
                const Text(
                  'Hola, adulto 👋',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                const _Info(
                  icon: Icons.download_rounded,
                  text: 'Para funcionar, «Enséñame el Mundo» necesita descargar una sola vez su '
                      'cerebro: el modelo Gemma 4 E2B. Pesa unos 2,4 GB.',
                ),
                const _Info(
                  icon: Icons.wifi_rounded,
                  text: 'Te recomendamos usar Wi-Fi y tener el móvil enchufado. '
                      'Asegúrate de tener al menos 3 GB libres.',
                ),
                const _Info(
                  icon: Icons.lock_rounded,
                  text: 'Después, todo funciona sin internet y dentro del móvil: las fotos y la voz '
                      'del peque nunca salen del dispositivo y se borran al cerrar la sesión.',
                ),
                const _Info(
                  icon: Icons.wb_sunny_rounded,
                  text: 'Zona de padres: mantén pulsado el solecito de arriba a la derecha durante 3 segundos.',
                ),
                const SizedBox(height: 20),
                switch (st.stage) {
                  SetupStage.checking => const Center(child: CircularProgressIndicator()),
                  SetupStage.downloading => Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: LinearProgressIndicator(
                            value: st.percent == 0 ? null : st.percent / 100,
                            minHeight: 18,
                            backgroundColor: Palette.skyDeep,
                            color: Palette.eyeLidShade,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${st.percent} %  ·  ${downloaded.toStringAsFixed(2)} de ${gb.toStringAsFixed(1)} GB',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Puedes dejar la app en segundo plano: la descarga continúa.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(onPressed: ctrl.cancel, child: const Text('Cancelar')),
                      ],
                    ),
                  SetupStage.failed || SetupStage.needsDownload => Column(
                      children: [
                        if (st.message != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(st.message!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                          ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Palette.eyeLidShade,
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                            textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Nunito'),
                          ),
                          onPressed: ctrl.download,
                          icon: const Icon(Icons.download_rounded),
                          label: Text(st.stage == SetupStage.failed ? 'Reintentar' : 'Descargar (2,4 GB)'),
                        ),
                      ],
                    ),
                  SetupStage.ready => const Center(child: Icon(Icons.check_circle_rounded, size: 48, color: Palette.eyeLidShade)),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text});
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

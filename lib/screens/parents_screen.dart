import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../state/buddy_controller.dart';
import '../state/providers.dart';
import '../state/settings_controller.dart';
import '../state/setup_controller.dart';

/// Zona de padres (oculta tras 3 s de pulsación en el solecito).
class ParentsScreen extends ConsumerStatefulWidget {
  const ParentsScreen({super.key});

  @override
  ConsumerState<ParentsScreen> createState() => _ParentsScreenState();
}

class _ParentsScreenState extends ConsumerState<ParentsScreen> {
  int? _saved;

  @override
  void initState() {
    super.initState();
    ref.read(memoryStoreProvider).count().then((n) {
      if (mounted) setState(() => _saved = n);
    });
  }

  Future<bool> _confirm(String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sí, borrar')),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(title: const Text('Zona de padres', style: TextStyle(fontWeight: FontWeight.w900))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Header('Voz'),
          ListTile(
            leading: const Icon(Icons.speed_rounded),
            title: const Text('Velocidad de la voz'),
            subtitle: Slider(
              value: s.speechRate,
              min: 0.25,
              max: 0.7,
              divisions: 9,
              label: s.speechRate < 0.4 ? 'Despacio' : (s.speechRate > 0.55 ? 'Rápido' : 'Normal'),
              onChanged: (v) => ctrl.update((x) => x.copyWith(speechRate: v)),
              onChangeEnd: (_) => ref.read(voiceServiceProvider).say(Phrases.of(s.lang).hello),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.translate_rounded),
            title: const Text('Idioma'),
            trailing: DropdownButton<String>(
              value: s.lang,
              items: [for (final e in kLanguages.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) => v == null ? null : ctrl.update((x) => x.copyWith(lang: v)),
            ),
          ),
          const _Header('Escucha'),
          SwitchListTile(
            secondary: const Icon(Icons.record_voice_over_rounded),
            title: const Text('Manos libres: «¡saca la foto!»'),
            subtitle: const Text('Tras cada respuesta escucha unos segundos por si el peque pide una foto con la voz.'),
            value: s.handsFree,
            onChanged: (v) => ctrl.update((x) => x.copyWith(handsFree: v)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.hearing_rounded),
            title: const Text('Transcribir la voz antes de enviarla'),
            subtitle: const Text(
              'Por defecto el audio va directo al modelo. Actívalo si el personaje no entiende bien '
              '(usa el reconocimiento de voz del sistema). Se activa solo si el audio directo falla.',
            ),
            value: s.hearing == HearingMode.transcribe,
            onChanged: (v) => ctrl.update((x) => x.copyWith(hearing: v ? HearingMode.transcribe : HearingMode.direct)),
          ),
          const _Header('Privacidad'),
          SwitchListTile(
            secondary: const Icon(Icons.photo_library_rounded),
            title: const Text('Guardar recuerdos'),
            subtitle: Text(
              'Guarda fotos y conversaciones solo en este móvil.'
              '${_saved != null ? ' Guardados ahora: $_saved.' : ''}\n'
              'Desactivado: todo se borra al cerrar la sesión.',
            ),
            value: s.saveMemories,
            onChanged: (v) => ctrl.update((x) => x.copyWith(saveMemories: v)),
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep_rounded, color: Palette.stop),
            title: const Text('Borrar historial'),
            subtitle: const Text('Borra la foto actual, la conversación y los recuerdos guardados.'),
            onTap: () async {
              if (!await _confirm('¿Borrar historial?', 'Se borrarán la conversación actual y todos los recuerdos guardados.')) {
                return;
              }
              await ref.read(buddyProvider.notifier).forgetEverything();
              if (!mounted) return;
              setState(() => _saved = 0);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Historial borrado')));
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_rounded),
            title: const Text('Permisos de cámara y micrófono'),
            subtitle: const Text('Abre los ajustes del sistema si los denegaste.'),
            onTap: openAppSettings,
          ),
          const _Header('Modelo'),
          ListTile(
            leading: const Icon(Icons.memory_rounded),
            title: const Text('Gemma 4 E2B (en el dispositivo)'),
            subtitle: const Text('Unos 2,4 GB. Borrarlo libera espacio; habrá que volver a descargarlo.'),
            trailing: TextButton(
              onPressed: () async {
                if (!await _confirm('¿Borrar el modelo?', 'Habrá que descargar de nuevo unos 2,4 GB.')) return;
                await ref.read(setupProvider.notifier).uninstall();
                if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
              },
              child: const Text('Borrar'),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Todo se procesa en el dispositivo. Ninguna foto, audio ni conversación se envía a internet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Palette.earShade)),
      );
}

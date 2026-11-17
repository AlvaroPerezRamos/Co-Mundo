/// Zona de padres: ajustes, privacidad y diagnóstico.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/listening/hearing_strategy.dart';
import '../../core/config/model_config.dart';
import '../../core/language/app_language.dart';
import '../../core/language/character_phrases.dart';
import '../../core/theme/app_theme.dart';
import '../../state/buddy_controller.dart';
import '../../state/providers.dart';
import '../../state/settings_controller.dart';
import '../../state/setup_controller.dart';
import 'diagnostics_screen.dart';

/// Ajustes para el adulto. Se abre manteniendo pulsado el sol 3 segundos.
class ParentsScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const ParentsScreen({super.key});

  @override
  ConsumerState<ParentsScreen> createState() => _ParentsScreenState();
}

class _ParentsScreenState extends ConsumerState<ParentsScreen> {
  int? _savedMemoriesCount;

  @override
  void initState() {
    super.initState();
    ref.read(memoryRepositoryProvider).count().then((memoriesCount) {
      if (mounted) setState(() => _savedMemoriesCount = memoriesCount);
    });
  }

  Future<bool> _confirmDeletion({required String title, required String body}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sí, borrar')),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _forgetHistory() async {
    final confirmed = await _confirmDeletion(
      title: '¿Borrar el historial?',
      body: 'Se borrarán la conversación actual y todos los recuerdos guardados.',
    );
    if (!confirmed) return;
    await ref.read(buddyProvider.notifier).forgetEverything();
    if (!mounted) return;
    setState(() => _savedMemoriesCount = 0);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Historial borrado')));
  }

  Future<void> _deleteModel() async {
    final confirmed = await _confirmDeletion(
      title: '¿Borrar el modelo?',
      body: 'Habrá que descargar de nuevo unos 2,4 GB.',
    );
    if (!confirmed) return;
    await ref.read(setupProvider.notifier).uninstallModel();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  String _speechRateLabel(double speechRate) {
    if (speechRate < 0.4) return 'Despacio';
    if (speechRate > 0.55) return 'Rápido';
    return 'Normal';
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final settingsController = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        title: const Text('Zona de padres', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeader('Voz'),
          ListTile(
            leading: const Icon(Icons.speed_rounded),
            title: const Text('Velocidad de la voz'),
            subtitle: Slider(
              value: settings.speechRate,
              min: 0.25,
              max: 0.7,
              divisions: 9,
              label: _speechRateLabel(settings.speechRate),
              onChanged: (speechRate) =>
                  settingsController.update((current) => current.copyWith(speechRate: speechRate)),
              onChangeEnd: (_) =>
                  ref.read(speechSynthesizerProvider).say(CharacterPhrases.forLanguage(settings.language).greeting),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.translate_rounded),
            title: const Text('Idioma'),
            trailing: DropdownButton<AppLanguage>(
              value: settings.language,
              items: [
                for (final language in AppLanguage.values)
                  DropdownMenuItem(value: language, child: Text(language.displayName)),
              ],
              onChanged: (language) {
                if (language != null) settingsController.update((current) => current.copyWith(language: language));
              },
            ),
          ),
          const _SectionHeader('Escucha'),
          SwitchListTile(
            secondary: const Icon(Icons.record_voice_over_rounded),
            title: const Text('Manos libres: «¡saca la foto!»'),
            subtitle: const Text('Tras cada respuesta escucha unos segundos por si el niño pide una foto con la voz.'),
            value: settings.handsFree,
            onChanged: (handsFree) => settingsController.update((current) => current.copyWith(handsFree: handsFree)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.hearing_rounded),
            title: const Text('Enviar siempre el audio al modelo'),
            subtitle: const Text(
              'Por defecto se usa el reconocimiento de voz del propio móvil, que es más rápido. Actívalo si el '
              'personaje no entiende bien al niño.',
            ),
            value: settings.hearingPreference == HearingPreference.alwaysAudio,
            onChanged: (alwaysAudio) => settingsController.update(
              (current) => current.copyWith(
                hearingPreference: alwaysAudio ? HearingPreference.alwaysAudio : HearingPreference.automatic,
              ),
            ),
          ),
          const _SectionHeader('Privacidad'),
          SwitchListTile(
            secondary: const Icon(Icons.photo_library_rounded),
            title: const Text('Guardar recuerdos'),
            subtitle: Text(
              'Guarda fotos y conversaciones solo en este móvil.'
              '${_savedMemoriesCount != null ? ' Guardados ahora: $_savedMemoriesCount.' : ''}\n'
              'Desactivado: todo se olvida al cerrar la sesión.',
            ),
            value: settings.saveMemories,
            onChanged: (saveMemories) =>
                settingsController.update((current) => current.copyWith(saveMemories: saveMemories)),
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep_rounded, color: Palette.stop),
            title: const Text('Borrar historial'),
            subtitle: const Text('Borra la foto actual, la conversación y los recuerdos guardados.'),
            onTap: _forgetHistory,
          ),
          ListTile(
            leading: const Icon(Icons.settings_rounded),
            title: const Text('Permisos de cámara y micrófono'),
            subtitle: const Text('Abre los ajustes del sistema si se denegaron.'),
            onTap: ref.read(systemSettingsProvider).openAppPermissions,
          ),
          const _SectionHeader('Modelo'),
          ListTile(
            leading: const Icon(Icons.memory_rounded),
            title: const Text('${ModelConfig.displayName} (en el dispositivo)'),
            subtitle: const Text('Unos 2,4 GB. Borrarlo libera espacio; habrá que volver a descargarlo.'),
            trailing: TextButton(onPressed: _deleteModel, child: const Text('Borrar')),
          ),
          ListTile(
            leading: const Icon(Icons.query_stats_rounded),
            title: const Text('Diagnóstico'),
            subtitle: const Text('Tiempos de respuesta y detalle de cada turno.'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DiagnosticsScreen())),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Palette.earShade),
    ),
  );
}

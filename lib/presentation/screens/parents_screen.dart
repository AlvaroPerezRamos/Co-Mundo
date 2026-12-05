// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Zona de padres: ajustes, privacidad y diagnóstico.

/// Zona de padres: ajustes, privacidad y diagnóstico.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/listening/hearing_strategy.dart';
import '../../core/config/model_config.dart';
import '../../core/language/app_language.dart';
import '../../core/language/character_phrases.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/buddy_look.dart';
import '../../domain/models/voice_option.dart';
import '../../domain/ports/speech_synthesizer.dart';
import '../../l10n/app_localizations.dart';
import '../../state/buddy_controller.dart';
import '../../state/providers.dart';
import '../../state/settings_controller.dart';
import '../../state/setup_controller.dart';
import '../widgets/buddy_character.dart';
import '../widgets/child_age_selector.dart';
import '../widgets/scene_backdrop.dart';
import 'diagnostics_screen.dart';
import 'parent_setup_screen.dart';
import 'tutorial_screen.dart';

/// Ajustes para el adulto. Se abre manteniendo pulsado el sol 3 segundos e
/// introduciendo el PIN (`ParentUnlockScreen`).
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
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(l10n.parentsConfirmDelete)),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _forgetHistory() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirmDeletion(
      title: l10n.parentsClearHistoryConfirmTitle,
      body: l10n.parentsClearHistoryConfirmBody,
    );
    if (!confirmed) return;
    await ref.read(buddyProvider.notifier).forgetEverything();
    if (!mounted) return;
    setState(() => _savedMemoriesCount = 0);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.parentsHistoryCleared)));
  }

  Future<void> _deleteModel() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirmDeletion(
      title: l10n.parentsDeleteModelConfirmTitle,
      body: l10n.parentsDeleteModelConfirmBody,
    );
    if (!confirmed) return;
    await ref.read(setupProvider.notifier).uninstallModel();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _changePin() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParentSetupScreen(
          askChildAge: false,
          onFinished: (setupContext) {
            // Se obtienen antes de cerrar la pantalla, mientras su contexto sigue activo.
            final messenger = ScaffoldMessenger.of(setupContext);
            final savedMessage = AppLocalizations.of(setupContext).pinSaved;
            Navigator.of(setupContext).pop();
            messenger.showSnackBar(SnackBar(content: Text(savedMessage)));
          },
        ),
      ),
    );
  }

  Future<void> _repeatTutorial() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TutorialScreen(onFinished: (tutorialContext) => Navigator.of(tutorialContext).pop()),
      ),
    );
  }

  String _speechRateLabel(double speechRate, AppLocalizations l10n) {
    if (speechRate < 0.4) return l10n.parentsSpeechRateSlow;
    if (speechRate > 0.55) return l10n.parentsSpeechRateFast;
    return l10n.parentsSpeechRateNormal;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final settingsController = ref.read(settingsProvider.notifier);
    final savedMemoriesCount = _savedMemoriesCount;
    final saveMemoriesDescription = [
      l10n.parentsSaveMemoriesSubtitle,
      if (savedMemoriesCount != null) ' ${l10n.parentsSavedMemoriesCount(savedMemoriesCount)}',
      '\n${l10n.parentsSaveMemoriesOffNote}',
    ].join();

    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        title: Text(l10n.parentsTitle, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader(l10n.parentsSectionChild),
          ListTile(
            leading: const Icon(Icons.child_care_rounded),
            title: Text(l10n.parentsChildAgeTitle),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.parentsChildAgeSubtitle),
                  const SizedBox(height: 8),
                  ChildAgeSelector(
                    selectedAge: settings.effectiveChildAge,
                    onSelected: (age) => settingsController.update((current) => current.copyWith(childAge: age)),
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.school_rounded),
            title: Text(l10n.parentsTutorialTitle),
            subtitle: Text(l10n.parentsTutorialSubtitle),
            onTap: _repeatTutorial,
          ),
          _SectionHeader(l10n.parentsSectionLook),
          const _LookEditor(),
          _SectionHeader(l10n.parentsSectionVoice),
          ListTile(
            leading: const Icon(Icons.speed_rounded),
            title: Text(l10n.parentsSpeechRate),
            subtitle: Slider(
              value: settings.speechRate,
              min: 0.25,
              max: 0.7,
              divisions: 9,
              label: _speechRateLabel(settings.speechRate, l10n),
              onChanged: (speechRate) =>
                  settingsController.update((current) => current.copyWith(speechRate: speechRate)),
              onChangeEnd: (_) =>
                  ref.read(speechSynthesizerProvider).say(CharacterPhrases.forLanguage(settings.language).greeting),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.translate_rounded),
            title: Text(l10n.parentsLanguage),
            // En el subtítulo y no a la derecha: «Español (Latinoamérica)» es tan
            // ancho que, a la derecha, partía el título en «Idio-ma».
            subtitle: DropdownButton<AppLanguage>(
              isExpanded: true,
              value: settings.language,
              items: [
                for (final language in AppLanguage.values)
                  DropdownMenuItem(value: language, child: Text(language.displayName)),
              ],
              onChanged: (language) {
                // Las voces son de un idioma concreto: al cambiarlo se vuelve a la automática.
                if (language != null) {
                  settingsController.update((current) => current.copyWith(language: language, voiceName: () => null));
                }
              },
            ),
          ),
          const _VoiceTile(),
          _SectionHeader(l10n.parentsSectionListening),
          SwitchListTile(
            secondary: const Icon(Icons.record_voice_over_rounded),
            title: Text(l10n.parentsHandsFreeTitle),
            subtitle: Text(l10n.parentsHandsFreeSubtitle),
            value: settings.handsFree,
            onChanged: (handsFree) => settingsController.update((current) => current.copyWith(handsFree: handsFree)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.hearing_rounded),
            title: Text(l10n.parentsAlwaysAudioTitle),
            subtitle: Text(l10n.parentsAlwaysAudioSubtitle),
            value: settings.hearingPreference == HearingPreference.alwaysAudio,
            onChanged: (alwaysAudio) => settingsController.update(
              (current) => current.copyWith(
                hearingPreference: alwaysAudio ? HearingPreference.alwaysAudio : HearingPreference.automatic,
              ),
            ),
          ),
          _SectionHeader(l10n.parentsSectionPrivacy),
          SwitchListTile(
            secondary: const Icon(Icons.photo_library_rounded),
            title: Text(l10n.parentsSaveMemoriesTitle),
            subtitle: Text(saveMemoriesDescription),
            value: settings.saveMemories,
            onChanged: (saveMemories) =>
                settingsController.update((current) => current.copyWith(saveMemories: saveMemories)),
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep_rounded, color: Palette.stop),
            title: Text(l10n.parentsClearHistoryTitle),
            subtitle: Text(l10n.parentsClearHistorySubtitle),
            onTap: _forgetHistory,
          ),
          ListTile(
            leading: const Icon(Icons.settings_rounded),
            title: Text(l10n.parentsPermissionsTitle),
            subtitle: Text(l10n.parentsPermissionsSubtitle),
            onTap: ref.read(systemSettingsProvider).openAppPermissions,
          ),
          ListTile(
            leading: const Icon(Icons.password_rounded),
            title: Text(l10n.parentsChangePinTitle),
            subtitle: Text(l10n.parentsChangePinSubtitle),
            onTap: _changePin,
          ),
          _SectionHeader(l10n.parentsSectionModel),
          ListTile(
            leading: const Icon(Icons.memory_rounded),
            title: Text(l10n.parentsModelOnDevice(ModelConfig.displayName)),
            subtitle: Text(l10n.parentsModelSubtitle),
            trailing: TextButton(onPressed: _deleteModel, child: Text(l10n.delete)),
          ),
          ListTile(
            leading: const Icon(Icons.query_stats_rounded),
            title: Text(l10n.diagnosticsTitle),
            subtitle: Text(l10n.parentsDiagnosticsSubtitle),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DiagnosticsScreen())),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.parentsPrivacyFooter,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

/// Vista previa del personaje sobre su fondo y selectores de fondo, color y antena.
///
/// La vista previa mueve la boca cuando suena la voz (por ejemplo, al probar
/// una voz), así que también sirve para ver al personaje hablando.
class _LookEditor extends ConsumerWidget {
  const _LookEditor();

  /// Altura de la vista previa.
  static const double _previewHeight = 190;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final buddyLook = ref.watch(settingsProvider.select((settings) => settings.buddyLook));
    final speechSynthesizer = ref.read(speechSynthesizerProvider);
    void changeLook(BuddyLook Function(BuddyLook current) change) =>
        ref.read(settingsProvider.notifier).update((current) => current.copyWith(buddyLook: change(current.buddyLook)));

    /// Fila de chips con una opción por cada valor de [options].
    Widget optionRow<T extends Enum>({
      required String title,
      required List<T> options,
      required T selected,
      required String Function(T option) label,
      required ValueChanged<T> onSelected,
    }) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(label(option)),
                  selected: option == selected,
                  onSelected: (_) => onSelected(option),
                ),
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.parentsLookSubtitle),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: _previewHeight,
              width: double.infinity,
              child: SceneBackdrop(
                background: buddyLook.background,
                child: Center(
                  child: BuddyCharacter(
                    mood: BuddyMood.idle,
                    isTalking: speechSynthesizer.isSpeaking,
                    spokenWordCount: speechSynthesizer.spokenWordCount,
                    size: _previewHeight * 0.75,
                    look: buddyLook,
                  ),
                ),
              ),
            ),
          ),
          optionRow(
            title: l10n.parentsLookBackground,
            options: SceneBackground.values,
            selected: buddyLook.background,
            label: (background) => l10n.lookBackgroundName(background.name),
            onSelected: (background) => changeLook((current) => current.copyWith(background: background)),
          ),
          optionRow(
            title: l10n.parentsLookColor,
            options: BuddyColor.values,
            selected: buddyLook.color,
            label: (color) => l10n.lookColorName(color.name),
            onSelected: (color) => changeLook((current) => current.copyWith(color: color)),
          ),
          optionRow(
            title: l10n.parentsLookAntenna,
            options: AntennaTip.values,
            selected: buddyLook.antennaTip,
            label: (antennaTip) => l10n.lookAntennaName(antennaTip.name),
            onSelected: (antennaTip) => changeLook((current) => current.copyWith(antennaTip: antennaTip)),
          ),
        ],
      ),
    );
  }
}

/// Selector de la voz del personaje, con un botón para escucharla.
///
/// Solo lista las voces sin conexión del idioma activo, así que elegir una
/// nunca hace que el texto salga del móvil.
class _VoiceTile extends ConsumerWidget {
  const _VoiceTile();

  /// Aplica la voz de [settings] y dice el saludo del personaje con ella.
  ///
  /// Configura la voz aquí, sin esperar a que lo haga `BuddyController`, para
  /// que el saludo suene ya con la voz nueva y no con la anterior.
  static Future<void> _preview(SpeechSynthesizer speechSynthesizer, AppSettings settings) async {
    await speechSynthesizer.configure(
      localeTag: settings.language.localeTag,
      speechRate: settings.speechRate,
      voiceName: settings.voiceName,
    );
    await speechSynthesizer.say(CharacterPhrases.forLanguage(settings.language).greeting);
  }

  /// Cuántas voces tienen nombre propio en `parentsVoiceName`.
  static const int _namedVoicesCount = 10;

  /// «Brisa · es-ES · alta calidad».
  ///
  /// El nombre interno de la voz (`es-es-x-eea-local`) no le dice nada al
  /// adulto, así que cada posición de la lista (de mejor a peor, empezando en
  /// 0) recibe un nombre neutro. Son neutros a propósito: Android no informa
  /// del género de las voces y un nombre de chico o de chica sería adivinar.
  /// A partir de la undécima se numeran.
  static String _voiceLabel(VoiceOption voice, int position, AppLocalizations l10n) => [
    if (position < _namedVoicesCount)
      l10n.parentsVoiceName('voice$position')
    else
      l10n.parentsVoiceNumbered(position + 1),
    voice.localeTag,
    if (voice.isHighQuality) l10n.parentsVoiceHighQuality,
  ].join(' · ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final offlineVoices = ref.watch(offlineVoicesProvider(settings.language.localeTag));

    Widget voiceDropdown(List<VoiceOption> voices) => DropdownButton<String?>(
      isExpanded: true,
      // Si la voz guardada se ha desinstalado, se muestra la automática, que es la que suena.
      value: voices.any((voice) => voice.name == settings.voiceName) ? settings.voiceName : null,
      items: [
        DropdownMenuItem<String?>(child: Text(l10n.parentsVoiceAutomatic)),
        for (final (index, voice) in voices.indexed)
          DropdownMenuItem<String?>(
            value: voice.name,
            child: Text(_voiceLabel(voice, index, l10n), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (voiceName) async {
        // Se leen antes de esperar: la pantalla puede cerrarse mientras tanto.
        final settingsController = ref.read(settingsProvider.notifier);
        final speechSynthesizer = ref.read(speechSynthesizerProvider);
        final chosenSettings = ref.read(settingsProvider).copyWith(voiceName: () => voiceName);
        await settingsController.update((current) => current.copyWith(voiceName: () => voiceName));
        await _preview(speechSynthesizer, chosenSettings);
      },
    );

    return ListTile(
      leading: const Icon(Icons.record_voice_over_rounded),
      title: Text(l10n.parentsVoiceTitle),
      trailing: IconButton(
        icon: const Icon(Icons.play_circle_rounded),
        tooltip: l10n.parentsVoiceListen,
        onPressed: () => _preview(ref.read(speechSynthesizerProvider), settings),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            switch (offlineVoices) {
              AsyncData(value: final voices) when voices.isNotEmpty => voiceDropdown(voices),
              AsyncData() || AsyncError() => Text(l10n.parentsVoiceNone),
              _ => const LinearProgressIndicator(),
            },
            const SizedBox(height: 4),
            Text(l10n.parentsVoiceInstallHint),
          ],
        ),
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

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-02
// Versión: 1.0.0
// Descripción: Tutorial de uso responsable, pensado para hacerse con un adulto al lado.

/// Tutorial de uso responsable, pensado para hacerse con un adulto al lado.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/ports/speech_synthesizer.dart';
import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../state/settings_controller.dart';
import '../widgets/buddy_character.dart';
import '../widgets/magic_ear.dart';
import '../widgets/magic_eye.dart';
import '../widgets/photo_tips_illustration.dart';

/// Contenido de una página del tutorial.
final class _TutorialPage {
  const _TutorialPage({required this.illustration, required this.title, required this.body, required this.spoken});

  /// Dibujo de la página.
  final Widget illustration;

  /// Título corto.
  final String title;

  /// Texto de la página.
  final String body;

  /// Si el personaje lee [body] en voz alta. Las páginas para el adulto no se leen.
  final bool spoken;
}

/// Explica cómo se usa Co-Mundo y cómo usarlo con responsabilidad.
///
/// La primera y la última página van dirigidas al adulto: le piden que haga
/// el tutorial junto al niño y que lo cierre él («Lo hemos hecho juntos»).
/// Las del medio las lee el personaje en voz alta, porque un niño de 3 o 4
/// años todavía no lee.
///
/// Tiene dos usos:
/// - **Primera ejecución** (sin [onFinished]): al terminar se guarda en los
///   ajustes y `CoMundoApp` pasa sola a la pantalla siguiente.
/// - **Repetirlo desde la zona de padres**: al terminar llama a [onFinished].
class TutorialScreen extends ConsumerStatefulWidget {
  /// Crea el tutorial.
  const TutorialScreen({super.key, this.onFinished});

  /// Acción al terminar; recibe el contexto de esta pantalla.
  final void Function(BuildContext context)? onFinished;

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen> {
  static const Duration _pageTransition = Duration(milliseconds: 300);
  static const double _illustrationHeight = 220;

  final PageController _pageController = PageController();

  /// Volumen fijo a cero para dibujar la oreja sin que escuche.
  final ValueNotifier<double> _silentInputLevel = ValueNotifier(0);

  /// Se guarda al crear la pantalla porque `ref` no se puede usar en [dispose].
  late final SpeechSynthesizer _speech;

  /// Se completa cuando la voz está configurada con el idioma y la velocidad elegidos.
  late final Future<void> _voiceReady;

  int _currentPageIndex = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechSynthesizerProvider);
    final settings = ref.read(settingsProvider);
    // En la primera ejecución el personaje aún no ha preparado la voz.
    _voiceReady = _speech.initialize(
      localeTag: settings.language.localeTag,
      speechRate: settings.speechRate,
      voiceName: settings.voiceName,
    );
  }

  @override
  void dispose() {
    unawaited(_speech.stop());
    _pageController.dispose();
    _silentInputLevel.dispose();
    super.dispose();
  }

  List<_TutorialPage> _buildPages(AppLocalizations l10n) => [
    _TutorialPage(
      illustration: const Icon(Icons.family_restroom_rounded, size: 140, color: Palette.eyelidShade),
      title: l10n.tutorialAdultTitle,
      body: l10n.tutorialAdultBody,
      spoken: false,
    ),
    _TutorialPage(
      illustration: const MagicEye(isOpen: false, width: 220),
      title: l10n.tutorialEyeTitle,
      body: l10n.tutorialEyeBody,
      spoken: true,
    ),
    _TutorialPage(
      illustration: PhotoTipsIllustration(
        goodLabel: l10n.photoTipGood,
        darkLabel: l10n.photoTipDark,
        clutteredLabel: l10n.photoTipCluttered,
        farLabel: l10n.photoTipFar,
      ),
      title: l10n.tutorialPhotoTitle,
      body: l10n.tutorialPhotoBody,
      spoken: true,
    ),
    _TutorialPage(
      illustration: MagicEar(
        size: 170,
        isListening: false,
        inputLevel: _silentInputLevel,
        onPressed: () {},
        onReleased: ({required cancelled}) {},
        enabled: false,
      ),
      title: l10n.tutorialEarTitle,
      body: l10n.tutorialEarBody,
      spoken: true,
    ),
    _TutorialPage(
      illustration: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.face_rounded, size: 130, color: Palette.earShade),
          Icon(Icons.block_rounded, size: 190, color: Palette.stop.withValues(alpha: 0.85)),
        ],
      ),
      title: l10n.tutorialPeopleTitle,
      body: l10n.tutorialPeopleBody,
      spoken: true,
    ),
    _TutorialPage(
      illustration: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.warning_amber_rounded, size: 120, color: Palette.stop),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.electrical_services_rounded, size: 56, color: Palette.ink),
              SizedBox(width: 20),
              Icon(Icons.local_fire_department_rounded, size: 56, color: Palette.ink),
              SizedBox(width: 20),
              Icon(Icons.medication_rounded, size: 56, color: Palette.ink),
            ],
          ),
        ],
      ),
      title: l10n.tutorialDangerTitle,
      body: l10n.tutorialDangerBody,
      spoken: true,
    ),
    _TutorialPage(
      illustration: BuddyCharacter(
        mood: BuddyMood.idle,
        isTalking: _speech.isSpeaking,
        spokenWordCount: _speech.spokenWordCount,
        size: 200,
        look: ref.read(settingsProvider).buddyLook,
      ),
      title: l10n.tutorialStopTitle,
      body: l10n.tutorialStopBody,
      spoken: true,
    ),
    _TutorialPage(
      illustration: const Icon(Icons.verified_user_rounded, size: 140, color: Palette.eyelidShade),
      title: l10n.tutorialDoneTitle,
      body: l10n.tutorialDoneBody,
      spoken: false,
    ),
  ];

  /// Lee la página [page] en voz alta, cortando lo que se estuviera diciendo.
  Future<void> _speakPage(_TutorialPage page) async {
    await _voiceReady;
    await _speech.stop();
    if (!mounted || !page.spoken) return;
    await _speech.say(page.body);
  }

  void _goToPage(int pageIndex) =>
      unawaited(_pageController.animateToPage(pageIndex, duration: _pageTransition, curve: Curves.easeOut));

  /// Marca el tutorial como hecho y continúa.
  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    await _speech.stop();
    await ref.read(settingsProvider.notifier).update((current) => current.copyWith(tutorialCompleted: true));
    if (!mounted) return;
    widget.onFinished?.call(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pages = _buildPages(l10n);
    final currentPage = pages[_currentPageIndex];
    final isLastPage = _currentPageIndex == pages.length - 1;

    return Scaffold(
      backgroundColor: Palette.cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: _PageDots(
                          pageCount: pages.length,
                          currentPageIndex: _currentPageIndex,
                          semanticsLabel: l10n.semanticsTutorialPage(_currentPageIndex + 1, pages.length),
                        ),
                      ),
                      // En la última página se oculta pero conserva su hueco, para que los puntos no se muevan.
                      Visibility.maintain(
                        visible: !isLastPage,
                        child: TextButton(onPressed: _finishing ? null : _finish, child: Text(l10n.tutorialSkip)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (pageIndex) {
                      setState(() => _currentPageIndex = pageIndex);
                      unawaited(_speakPage(pages[pageIndex]));
                    },
                    children: [
                      for (final page in pages)
                        SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              SizedBox(
                                height: _illustrationHeight,
                                child: Center(child: page.illustration),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                page.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                page.body,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 20, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      // Huecos del mismo ancho a ambos lados para que el botón central quede centrado.
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _currentPageIndex == 0
                              ? null
                              : TextButton(
                                  onPressed: () => _goToPage(_currentPageIndex - 1),
                                  child: Text(l10n.tutorialBack),
                                ),
                        ),
                      ),
                      if (currentPage.spoken)
                        IconButton.filledTonal(
                          tooltip: l10n.tutorialListenAgain,
                          iconSize: 32,
                          onPressed: () => unawaited(_speakPage(currentPage)),
                          icon: const Icon(Icons.volume_up_rounded),
                        ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: Palette.eyelidShade),
                            onPressed: _finishing
                                ? null
                                : isLastPage
                                ? _finish
                                : () => _goToPage(_currentPageIndex + 1),
                            child: Text(isLastPage ? l10n.tutorialFinish : l10n.next),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Puntos que indican en qué página del tutorial se está.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.pageCount, required this.currentPageIndex, required this.semanticsLabel});

  final int pageCount;
  final int currentPageIndex;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var pageIndex = 0; pageIndex < pageCount; pageIndex++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: pageIndex == currentPageIndex ? 22 : 10,
              height: 10,
              decoration: BoxDecoration(
                color: pageIndex == currentPageIndex ? Palette.eyelidShade : Palette.skyDeep,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
        ],
      ),
    );
  }
}

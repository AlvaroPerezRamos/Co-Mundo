// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Pantalla del niño: personaje, ojo y oreja.

/// Pantalla del niño: personaje, ojo y oreja.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/diagram_topic.dart';
import '../../state/buddy_controller.dart';
import '../../state/buddy_state.dart';
import '../../state/providers.dart';
import '../widgets/bubbles.dart';
import '../widgets/buddy_character.dart';
import '../widgets/diagram_card.dart';
import '../widgets/magic_ear.dart';
import '../widgets/magic_eye.dart';
import '../widgets/parent_gate.dart';
import 'parent_unlock_screen.dart';

/// Pantalla principal. No necesita leer: todo se entiende con dibujos y voz.
class HomeScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) => ref.read(buddyProvider.notifier).wakeUp());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    final buddyController = ref.read(buddyProvider.notifier);
    if (lifecycleState == AppLifecycleState.paused || lifecycleState == AppLifecycleState.hidden) {
      buddyController.onPaused();
    }
    if (lifecycleState == AppLifecycleState.resumed) buddyController.onResumed();
  }

  static BuddyMood _moodFor(BuddyPhase phase) => switch (phase) {
    BuddyPhase.waking => BuddyMood.sleeping,
    BuddyPhase.idle => BuddyMood.idle,
    BuddyPhase.looking => BuddyMood.looking,
    BuddyPhase.listening => BuddyMood.listening,
    BuddyPhase.thinking => BuddyMood.thinking,
    BuddyPhase.answering => BuddyMood.talking,
  };

  static String _bubbleTextFor(BuddyState buddyState) => switch (buddyState.phase) {
    BuddyPhase.listening => buddyState.heardTranscript,
    BuddyPhase.answering || BuddyPhase.thinking => buddyState.answer,
    _ => buddyState.answer.isNotEmpty ? buddyState.answer : buddyState.characterLine,
  };

  Future<void> _openParentsZone() async {
    await ref.read(buddyProvider.notifier).onPaused();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ParentUnlockScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final buddyState = ref.watch(buddyProvider);
    final buddyController = ref.read(buddyProvider.notifier);
    final speechSynthesizer = ref.read(speechSynthesizerProvider);
    final voiceRecorder = ref.read(voiceRecorderProvider);
    final photoCamera = ref.read(photoCameraProvider);
    final isLooking = buddyState.phase == BuddyPhase.looking;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.sky, Palette.cream],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final screenWidth = constraints.maxWidth;
              final screenHeight = constraints.maxHeight;
              final controlSize = (screenWidth * 0.30).clamp(96.0, 170.0);
              final closedEyeRect = Rect.fromLTWH(
                screenWidth * 0.06,
                screenHeight - controlSize * 0.95 - 12,
                controlSize * 1.15,
                controlSize * 0.9,
              );
              final openEyeWidth = screenWidth * 0.9;
              final openEyeRect = Rect.fromCenter(
                center: Offset(screenWidth / 2, screenHeight * 0.45),
                width: openEyeWidth,
                height: openEyeWidth * 0.78,
              );
              final eyeRect = isLooking ? openEyeRect : closedEyeRect;
              final memoryBubbleSize = (screenWidth * 0.28).clamp(90.0, 150.0);
              const memoryBubbleTop = 12.0;
              // El sol de la zona de padres ocupa la esquina superior derecha (4 px de
              // margen + 60 px de alto): la burbuja nunca debe empezar por encima, o lo
              // tapa y se queda con sus toques.
              const parentGateBottom = 4.0 + 60 + 8;
              final diagram = buddyState.diagram;
              final diagramWidth = (screenWidth * 0.58).clamp(200.0, 360.0);
              // La burbuja de diálogo puede crecer hasta justo debajo de lo que haya
              // arriba (el diagrama o la foto): así las respuestas largas caben.
              final dialogueTop = switch ((diagram, buddyState.photo)) {
                (DiagramTopic(), _) => memoryBubbleTop + diagramWidth * DiagramCard.heightRatio + 8,
                (null, null) => parentGateBottom,
                (null, _) => memoryBubbleTop + memoryBubbleSize + 8,
              };

              return Stack(
                children: [
                  const _DriftingClouds(),
                  if (buddyState.photo != null)
                    Positioned(
                      left: 16,
                      top: memoryBubbleTop,
                      child: AnimatedOpacity(
                        // Mientras se enseña un diagrama, ocupa el sitio de la foto.
                        opacity: isLooking || diagram != null ? 0 : 1,
                        duration: const Duration(milliseconds: 250),
                        child: MemoryBubble(photo: buddyState.photo!, size: memoryBubbleSize),
                      ),
                    ),
                  if (diagram != null && !isLooking)
                    Positioned(
                      top: memoryBubbleTop,
                      left: (screenWidth - diagramWidth) / 2,
                      child: DiagramCard(
                        // La clave reinicia la animación de entrada al cambiar de diagrama.
                        key: ValueKey(diagram),
                        topic: diagram,
                        width: diagramWidth,
                        onClose: buddyController.closeDiagram,
                      ),
                    ),
                  Positioned(right: 4, top: 4, child: ParentGate(onUnlocked: _openParentsZone)),

                  // Personaje y burbuja.
                  Positioned.fill(
                    bottom: controlSize + 24,
                    top: dialogueTop,
                    child: AnimatedOpacity(
                      opacity: isLooking ? 0.25 : 1,
                      duration: const Duration(milliseconds: 300),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // Flexible: la burbuja ocupa como mucho el espacio que deja el personaje.
                          Flexible(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.06),
                              child: SpeechBubble(
                                text: _bubbleTextFor(buddyState),
                                isThinking: buddyState.phase == BuddyPhase.thinking,
                                maxHeight: double.infinity,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          BuddyCharacter(
                            mood: _moodFor(buddyState.phase),
                            isTalking: speechSynthesizer.isSpeaking,
                            spokenWordCount: speechSynthesizer.spokenWordCount,
                            size: (screenWidth * 0.58).clamp(180.0, 320.0),
                            onTap: buddyState.isBusy ? buddyController.hush : null,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Velo oscuro mientras el ojo mira.
                  IgnorePointer(
                    ignoring: !isLooking,
                    child: AnimatedOpacity(
                      opacity: isLooking ? 1 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Container(color: Palette.ink.withValues(alpha: 0.35)),
                    ),
                  ),

                  // El ojo: botón abajo a la izquierda que crece hasta ser el visor de la cámara.
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 480),
                    curve: Curves.easeOutBack,
                    left: eyeRect.left,
                    top: eyeRect.top,
                    width: eyeRect.width,
                    height: eyeRect.height,
                    child: LayoutBuilder(
                      builder: (_, eyeConstraints) => Center(
                        child: MagicEye(
                          isOpen: isLooking && buddyState.cameraReady,
                          width: eyeConstraints.maxWidth,
                          cameraPreview: buddyState.cameraReady ? photoCamera.buildPreview() : null,
                          countdown: buddyState.countdown,
                          onTap: buddyState.phase == BuddyPhase.waking || isLooking ? null : buddyController.tapEye,
                        ),
                      ),
                    ),
                  ),

                  // Mano de «¡para!», solo mientras piensa o habla.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: controlSize * 0.3,
                    child: Center(
                      child: AnimatedScale(
                        scale: buddyState.isBusy ? 1 : 0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutBack,
                        child: HushButton(onTap: buddyController.hush),
                      ),
                    ),
                  ),

                  // La oreja, abajo a la derecha.
                  Positioned(
                    right: screenWidth * 0.02 - controlSize * 0.15,
                    bottom: -controlSize * 0.12,
                    child: AnimatedOpacity(
                      opacity: isLooking ? 0 : 1,
                      duration: const Duration(milliseconds: 250),
                      child: IgnorePointer(
                        ignoring: isLooking || buddyState.phase == BuddyPhase.waking,
                        child: MagicEar(
                          size: controlSize,
                          isListening: buddyState.phase == BuddyPhase.listening,
                          inputLevel: voiceRecorder.inputLevel,
                          enabled: buddyState.phase != BuddyPhase.waking,
                          onPressed: buddyController.earDown,
                          onReleased: buddyController.earUp,
                        ),
                      ),
                    ),
                  ),

                  Positioned.fill(child: FlashOverlay(trigger: buddyState.flashCount)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Nubes de fondo que se desplazan muy despacio.
class _DriftingClouds extends StatefulWidget {
  const _DriftingClouds();

  @override
  State<_DriftingClouds> createState() => _DriftingCloudsState();
}

class _DriftingCloudsState extends State<_DriftingClouds> with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(vsync: this, duration: const Duration(seconds: 40))
    ..repeat();

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _drift,
          builder: (_, _) => CustomPaint(painter: _CloudsPainter(_drift.value)),
        ),
      ),
    );
  }
}

class _CloudsPainter extends CustomPainter {
  _CloudsPainter(this.driftProgress);

  final double driftProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.7);
    void paintCloud(double startX, double relativeY, double scale) {
      final cloudX = ((startX + driftProgress) % 1.3 - 0.15) * size.width;
      final origin = Offset(cloudX, relativeY * size.height);
      canvas
        ..drawCircle(origin, 26 * scale, cloudPaint)
        ..drawCircle(origin + Offset(30 * scale, -12 * scale), 32 * scale, cloudPaint)
        ..drawCircle(origin + Offset(62 * scale, 0), 24 * scale, cloudPaint)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(origin.dx, origin.dy - 4 * scale, 62 * scale, 28 * scale),
            Radius.circular(14 * scale),
          ),
          cloudPaint,
        );
    }

    paintCloud(0.1, 0.10, 1.0);
    paintCloud(0.65, 0.22, 0.7);
    paintCloud(1.05, 0.06, 0.8);
  }

  @override
  bool shouldRepaint(covariant _CloudsPainter oldDelegate) => oldDelegate.driftProgress != driftProgress;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../state/buddy_controller.dart';
import '../state/providers.dart';
import '../widgets/bubbles.dart';
import '../widgets/buddy_character.dart';
import '../widgets/magic_ear.dart';
import '../widgets/magic_eye.dart';
import '../widgets/parent_gate.dart';
import 'parents_screen.dart';

/// La pantalla del peque: personaje, ojito y orejita. Sin texto imprescindible.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(buddyProvider.notifier).wakeUp());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    final buddy = ref.read(buddyProvider.notifier);
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) buddy.onPaused();
    if (s == AppLifecycleState.resumed) buddy.onResumed();
  }

  BuddyMood _mood(Phase p) => switch (p) {
        Phase.waking => BuddyMood.sleeping,
        Phase.idle => BuddyMood.idle,
        Phase.looking => BuddyMood.looking,
        Phase.listening => BuddyMood.listening,
        Phase.thinking => BuddyMood.thinking,
        Phase.answering => BuddyMood.talking,
      };

  Future<void> _openParents() async {
    final buddy = ref.read(buddyProvider.notifier);
    await buddy.onPaused();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ParentsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(buddyProvider);
    final buddy = ref.read(buddyProvider.notifier);
    final voice = ref.read(voiceServiceProvider);
    final capture = ref.read(captureServiceProvider);
    final looking = st.phase == Phase.looking;

    final bubbleText = switch (st.phase) {
      Phase.listening => st.heard,
      Phase.answering || Phase.thinking => st.answer,
      _ => st.answer.isNotEmpty ? st.answer : st.line,
    };

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.sky, Palette.cream],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth, h = box.maxHeight;
            final controlSize = (w * 0.30).clamp(96.0, 170.0);
            final eyeClosed = Rect.fromLTWH(w * 0.06, h - controlSize * 0.95 - 12, controlSize * 1.15, controlSize * 0.9);
            final bigW = w * 0.9;
            final eyeOpen = Rect.fromCenter(center: Offset(w / 2, h * 0.45), width: bigW, height: bigW * 0.78);
            final eyeRect = looking ? eyeOpen : eyeClosed;
            final busy = st.busy;

            return Stack(
              children: [
                const _Clouds(),
                // Recuerdo (foto) arriba a la izquierda.
                if (st.photo != null)
                  Positioned(
                    left: 16,
                    top: 12,
                    child: AnimatedOpacity(
                      opacity: looking ? 0 : 1,
                      duration: const Duration(milliseconds: 250),
                      child: MemoryBubble(photo: st.photo!, size: (w * 0.28).clamp(90.0, 150.0)),
                    ),
                  ),
                // Zona de padres escondida (mantener 3 s).
                Positioned(right: 4, top: 4, child: ParentGate(onUnlocked: _openParents)),

                // Personaje + burbuja.
                Positioned.fill(
                  bottom: controlSize + 24,
                  top: 24,
                  child: AnimatedOpacity(
                    opacity: looking ? 0.25 : 1,
                    duration: const Duration(milliseconds: 300),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: w * 0.06),
                          child: SpeechBubble(
                            text: bubbleText,
                            thinking: st.phase == Phase.thinking,
                            maxHeight: h * 0.30,
                          ),
                        ),
                        const SizedBox(height: 8),
                        BuddyCharacter(
                          mood: _mood(st.phase),
                          talking: voice.speaking,
                          wordTick: voice.wordTick,
                          size: (w * 0.58).clamp(180.0, 320.0),
                          onTap: busy ? buddy.hush : null,
                        ),
                      ],
                    ),
                  ),
                ),

                // Velo oscuro mientras el ojo mira.
                IgnorePointer(
                  ignoring: !looking,
                  child: AnimatedOpacity(
                    opacity: looking ? 1 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: Container(color: Palette.ink.withValues(alpha: 0.35)),
                  ),
                ),

                // EL OJITO: de botón (abajo izq.) a ojo gigante con la cámara.
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 480),
                  curve: Curves.easeOutBack,
                  left: eyeRect.left,
                  top: eyeRect.top,
                  width: eyeRect.width,
                  height: eyeRect.height,
                  child: LayoutBuilder(
                    builder: (_, c) => Center(
                      child: MagicEye(
                        open: looking && st.cameraReady,
                        width: c.maxWidth,
                        camera: capture.camera,
                        countdown: st.countdown,
                        onTap: st.phase == Phase.waking || looking ? null : buddy.tapEye,
                      ),
                    ),
                  ),
                ),

                // Mano de "¡para!" (solo cuando piensa o habla).
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: controlSize * 0.3,
                  child: Center(
                    child: AnimatedScale(
                      scale: busy ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: HushButton(onTap: buddy.hush),
                    ),
                  ),
                ),

                // LA OREJITA (abajo dcha.).
                Positioned(
                  right: w * 0.02 - controlSize * 0.15,
                  bottom: -controlSize * 0.12,
                  child: AnimatedOpacity(
                    opacity: looking ? 0 : 1,
                    duration: const Duration(milliseconds: 250),
                    child: IgnorePointer(
                      ignoring: looking || st.phase == Phase.waking,
                      child: MagicEar(
                        size: controlSize,
                        listening: st.phase == Phase.listening,
                        level: capture.level,
                        enabled: st.phase != Phase.waking,
                        onDown: buddy.earDown,
                        onUp: buddy.earUp,
                      ),
                    ),
                  ),
                ),

                Positioned.fill(child: FlashOverlay(trigger: st.flash)),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Nubecitas de fondo que se mueven muy despacio.
class _Clouds extends StatefulWidget {
  const _Clouds();
  @override
  State<_Clouds> createState() => _CloudsState();
}

class _CloudsState extends State<_Clouds> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _CloudPainter(_c.value)),
        ),
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  _CloudPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.7);
    void cloud(double x, double y, double s) {
      final dx = ((x + t) % 1.3 - 0.15) * size.width;
      final c = Offset(dx, y * size.height);
      canvas.drawCircle(c, 26 * s, p);
      canvas.drawCircle(c + Offset(30 * s, -12 * s), 32 * s, p);
      canvas.drawCircle(c + Offset(62 * s, 0), 24 * s, p);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(c.dx, c.dy - 4 * s, 62 * s, 28 * s), Radius.circular(14 * s)),
        p,
      );
    }

    cloud(0.1, 0.10, 1.0);
    cloud(0.65, 0.22, 0.7);
    cloud(1.05, 0.06, 0.8);
  }

  @override
  bool shouldRepaint(covariant _CloudPainter o) => o.t != t;
}

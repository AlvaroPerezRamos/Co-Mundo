/// Widget raíz de la app.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/setup_screen.dart';
import 'state/setup_controller.dart';

/// Aplicación Co-Mundo.
///
/// Muestra la pantalla de descarga hasta que el modelo está listo y, después,
/// la pantalla del niño.
class CoMundoApp extends ConsumerWidget {
  /// Crea la aplicación.
  const CoMundoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modelReady = ref.watch(setupProvider.select((setupState) => setupState.stage == SetupStage.ready));
    return MaterialApp(
      title: 'Co-Mundo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: modelReady ? const HomeScreen() : const SetupScreen(),
    );
  }
}

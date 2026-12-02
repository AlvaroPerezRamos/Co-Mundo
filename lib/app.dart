/// Widget raíz de la app.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/parent_setup_screen.dart';
import 'presentation/screens/setup_screen.dart';
import 'state/parent_lock_controller.dart';
import 'state/settings_controller.dart';
import 'state/setup_controller.dart';

/// Aplicación Co-Mundo.
///
/// Muestra, por orden:
/// 1. La configuración del adulto (edad del niño y PIN) si falta alguno de los dos.
///    Va antes que la descarga para que el adulto la complete mientras el modelo
///    se descarga: la descarga la gestiona [setupProvider], que ya está en marcha.
/// 2. La pantalla de descarga hasta que el modelo está listo.
/// 3. La pantalla del niño.
/// La interfaz sigue al idioma elegido en la zona de
/// padres; los textos están en `lib/l10n/*.arb`.
class CoMundoApp extends ConsumerWidget {
  /// Crea la aplicación.
  const CoMundoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modelReady = ref.watch(setupProvider.select((setupState) => setupState.stage == SetupStage.ready));
    final childAgeSet = ref.watch(settingsProvider.select((settings) => settings.childAge != null));
    final pinCreated = ref.watch(parentLockProvider.select((lockState) => lockState.hasPin));
    final languageCode = ref.watch(settingsProvider.select((settings) => settings.language.languageCode));
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: Locale(languageCode),
      // Se usan los delegados de material_ui y no AppLocalizations.localizationsDelegates:
      // gen-l10n registra los de flutter_localizations, que traducen la versión de
      // Material integrada en el framework, no la del paquete material_ui que usa la app
      // desde Flutter 3.50. Sin esto, los widgets de Material no encuentran sus textos.
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: AppLocalizations.supportedLocales,
      home: switch ((childAgeSet && pinCreated, modelReady)) {
        (false, _) => const ParentSetupScreen(),
        (true, false) => const SetupScreen(),
        (true, true) => const HomeScreen(),
      },
    );
  }
}

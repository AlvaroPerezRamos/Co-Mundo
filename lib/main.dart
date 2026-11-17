import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/setup_screen.dart';
import 'state/providers.dart';
import 'state/setup_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const EnsenameApp(),
    ),
  );
}

class EnsenameApp extends ConsumerWidget {
  const EnsenameApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(setupProvider);

    return MaterialApp(
      title: 'Enséñame el Mundo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: setup.stage == SetupStage.ready ? const HomeScreen() : const SetupScreen(),
    );
  }
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Punto de entrada de Co-Mundo.

/// Punto de entrada de Co-Mundo.
library;

import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'state/providers.dart';

/// Ruta de la licencia de la fuente Nunito dentro de los assets.
const String nunitoLicenseAsset = 'assets/fonts/OFL.txt';

/// Carga las preferencias y arranca la app con Riverpod.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicense();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(preferences)], child: const CoMundoApp()),
  );
}

/// Añade la licencia de Nunito al registro de licencias de Flutter.
///
/// Flutter registra solas las licencias de los paquetes, pero no las de las
/// fuentes que van como asset. La OFL exige que su texto acompañe a la fuente
/// al redistribuirla; así figura junto al resto en el APK. Se lee al pedir
/// las licencias, no al arrancar.
void _registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const ['Nunito'], await rootBundle.loadString(nunitoLicenseAsset));
  });
}

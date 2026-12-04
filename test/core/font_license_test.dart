// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-03
// Versión: 1.0.0
// Descripción: Tests de la licencia OFL de la fuente Nunito incluida en el APK.

import 'dart:io';

import 'package:co_mundo/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la licencia de Nunito está en los assets con su aviso de copyright', () {
    final licenseText = File(nunitoLicenseAsset).readAsStringSync();
    expect(licenseText, startsWith('Copyright 2014 The Nunito Project Authors'));
    expect(licenseText, contains('SIL OPEN FONT LICENSE Version 1.1'));
  });

  test('pubspec.yaml declara la licencia como asset para que viaje en el APK', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- $nunitoLicenseAsset'));
  });
}

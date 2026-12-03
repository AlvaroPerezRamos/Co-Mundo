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

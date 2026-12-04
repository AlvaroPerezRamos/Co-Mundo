// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [SystemSettings] con `permission_handler`.

/// Implementación de [SystemSettings] con `permission_handler`.
library;

import 'package:permission_handler/permission_handler.dart';

import '../../domain/ports/system_settings.dart';

/// Abre los ajustes del sistema mediante `permission_handler`.
class PermissionHandlerSystemSettings implements SystemSettings {
  @override
  Future<void> openAppPermissions() async {
    await openAppSettings();
  }
}

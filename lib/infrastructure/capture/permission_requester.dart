// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Petición de permisos del sistema.

/// Petición de permisos del sistema.
library;

import 'package:permission_handler/permission_handler.dart';

import '../../domain/models/permission_outcome.dart';

/// Comprueba un permiso y, si hace falta, lo pide.
abstract final class PermissionRequester {
  /// Devuelve el estado final de [permission] tras pedirlo si no estaba concedido.
  static Future<PermissionOutcome> ensure(Permission permission) async {
    var status = await permission.status;
    if (status.isGranted || status.isLimited) return PermissionOutcome.granted;
    if (status.isPermanentlyDenied || status.isRestricted) return PermissionOutcome.blocked;
    status = await permission.request();
    if (status.isGranted || status.isLimited) return PermissionOutcome.granted;
    return status.isPermanentlyDenied ? PermissionOutcome.blocked : PermissionOutcome.denied;
  }
}

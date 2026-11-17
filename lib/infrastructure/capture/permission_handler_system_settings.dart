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

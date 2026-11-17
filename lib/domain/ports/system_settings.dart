/// Contrato de acceso a los ajustes del sistema.
library;

/// Ajustes del sistema operativo relacionados con la app.
abstract interface class SystemSettings {
  /// Abre la pantalla de permisos de la app en los ajustes del sistema.
  Future<void> openAppPermissions();
}

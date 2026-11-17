/// Resultado de pedir un permiso del sistema.
library;

/// Estado de un permiso tras comprobarlo o pedirlo.
enum PermissionOutcome {
  /// Concedido.
  granted,

  /// Denegado esta vez; se puede volver a pedir.
  denied,

  /// Denegado de forma permanente; solo se puede cambiar desde los ajustes.
  blocked,
}

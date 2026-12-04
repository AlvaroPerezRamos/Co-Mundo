// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Resultado de pedir un permiso del sistema.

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

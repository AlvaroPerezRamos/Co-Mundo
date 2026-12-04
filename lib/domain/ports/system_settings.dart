// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato de acceso a los ajustes del sistema.

/// Contrato de acceso a los ajustes del sistema.
library;

/// Ajustes del sistema operativo relacionados con la app.
abstract interface class SystemSettings {
  /// Abre la pantalla de permisos de la app en los ajustes del sistema.
  Future<void> openAppPermissions();
}

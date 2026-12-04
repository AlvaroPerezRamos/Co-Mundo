// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato del estado de la red.

/// Contrato del estado de la red.
library;

/// Estado de la conexión, para decidir cuándo descargar el modelo.
abstract interface class NetworkStatus {
  /// Indica si hay Wi-Fi (o Ethernet) ahora mismo.
  Future<bool> isOnWifi();

  /// Emite `true` o `false` cada vez que cambia la disponibilidad de Wi-Fi.
  Stream<bool> get wifiChanges;
}

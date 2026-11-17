/// Contrato del estado de la red.
library;

/// Estado de la conexión, para decidir cuándo descargar el modelo.
abstract interface class NetworkStatus {
  /// Indica si hay Wi-Fi (o Ethernet) ahora mismo.
  Future<bool> isOnWifi();

  /// Emite `true` o `false` cada vez que cambia la disponibilidad de Wi-Fi.
  Stream<bool> get wifiChanges;
}

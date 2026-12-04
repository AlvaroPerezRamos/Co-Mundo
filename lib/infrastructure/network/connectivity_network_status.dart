// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Implementación de [NetworkStatus] con `connectivity_plus`.

/// Implementación de [NetworkStatus] con `connectivity_plus`.
library;

import 'package:connectivity_plus/connectivity_plus.dart';

import '../../domain/ports/network_status.dart';

/// Estado de la red según el sistema operativo.
class ConnectivityNetworkStatus implements NetworkStatus {
  final Connectivity _connectivity = Connectivity();

  static bool _includesWifi(List<ConnectivityResult> results) =>
      results.contains(ConnectivityResult.wifi) || results.contains(ConnectivityResult.ethernet);

  @override
  Future<bool> isOnWifi() async => _includesWifi(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get wifiChanges => _connectivity.onConnectivityChanged.map(_includesWifi);
}

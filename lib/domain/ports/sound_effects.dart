// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato de los efectos de sonido.

/// Contrato de los efectos de sonido.
library;

/// Efectos cortos del personaje.
abstract interface class SoundEffects {
  /// Prepara los reproductores.
  Future<void> initialize();

  /// Sonido del disparo de la foto.
  Future<void> playShutter();

  /// Sonido de cada número de la cuenta atrás.
  Future<void> playCountdownTick();

  /// Sonido de «empiezo a escuchar».
  Future<void> playListeningStart();

  /// Libera los reproductores.
  Future<void> dispose();
}

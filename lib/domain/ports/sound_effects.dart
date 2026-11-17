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

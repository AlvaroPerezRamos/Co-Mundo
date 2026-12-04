// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Voz instalada en el móvil que el adulto puede elegir para el personaje.

/// Voz instalada en el móvil que el adulto puede elegir para el personaje.
library;

/// Voz del motor de síntesis que funciona sin conexión.
///
/// Solo se ofrecen voces locales: así el texto que dice el personaje nunca
/// sale del móvil y no hay latencia de red.
final class VoiceOption {
  /// Crea una voz.
  const VoiceOption({
    required this.name,
    required this.localeTag,
    required this.qualityRank,
    required this.latencyRank,
  });

  /// Rango de calidad a partir del cual se considera «alta calidad».
  static const int highQualityRank = 3;

  /// Identificador interno de la voz en el motor (por ejemplo, `es-es-x-eea-local`).
  ///
  /// Es lo que se guarda en las preferencias; no se enseña al adulto porque no
  /// le dice nada.
  final String name;

  /// Región de la voz tal como la da el motor (en Android, `es-ES` o `es-US`).
  final String localeTag;

  /// Calidad de 1 (baja) a 4 (muy alta), según lo que declara el motor.
  final int qualityRank;

  /// Rapidez de 0 (desconocida) a 3 (muy baja latencia).
  final int latencyRank;

  /// Si el motor la declara de calidad alta o muy alta.
  bool get isHighQuality => qualityRank >= highQualityRank;

  @override
  bool operator ==(Object other) =>
      other is VoiceOption &&
      other.name == name &&
      other.localeTag == localeTag &&
      other.qualityRank == qualityRank &&
      other.latencyRank == latencyRank;

  @override
  int get hashCode => Object.hash(name, localeTag, qualityRank, latencyRank);

  @override
  String toString() => 'VoiceOption($name, $localeTag, quality $qualityRank, latency $latencyRank)';
}

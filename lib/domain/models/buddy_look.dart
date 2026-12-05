// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Aspecto del personaje y del fondo que elige el adulto.

/// Aspecto del personaje y del fondo que elige el adulto.
///
/// Solo guarda la elección; los colores y los dibujos los pone la capa de
/// presentación.
library;

/// Fondo de la pantalla del niño.
enum SceneBackground {
  /// Cielo de día con nubes (el de siempre).
  daySky,

  /// Atardecer con el sol bajo.
  sunset,

  /// Noche con luna y estrellas.
  night,

  /// Bosque con colinas y árboles.
  forest,
}

/// Color del cuerpo del personaje.
enum BuddyColor {
  /// Amarillo (el de siempre).
  sunny,

  /// Verde menta.
  mint,

  /// Rosa frambuesa.
  berry,

  /// Lavanda.
  lavender,
}

/// Remate de la antena del personaje.
enum AntennaTip {
  /// Bolita (el de siempre).
  ball,

  /// Estrella.
  star,

  /// Corazón.
  heart,

  /// Flor.
  flower,
}

/// Elección completa del aspecto.
final class BuddyLook {
  /// Crea un aspecto. Por defecto, el original de la app.
  const BuddyLook({
    this.background = SceneBackground.daySky,
    this.color = BuddyColor.sunny,
    this.antennaTip = AntennaTip.ball,
  });

  /// Fondo de la pantalla del niño.
  final SceneBackground background;

  /// Color del cuerpo.
  final BuddyColor color;

  /// Remate de la antena.
  final AntennaTip antennaTip;

  /// Copia con los campos indicados cambiados.
  BuddyLook copyWith({SceneBackground? background, BuddyColor? color, AntennaTip? antennaTip}) => BuddyLook(
    background: background ?? this.background,
    color: color ?? this.color,
    antennaTip: antennaTip ?? this.antennaTip,
  );

  @override
  bool operator ==(Object other) =>
      other is BuddyLook && other.background == background && other.color == color && other.antennaTip == antennaTip;

  @override
  int get hashCode => Object.hash(background, color, antennaTip);
}

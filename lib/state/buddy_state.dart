// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Estado de la experiencia del niño.

/// Estado de la experiencia del niño.
library;

import 'dart:typed_data';

import '../domain/models/diagram_topic.dart';

/// Fases de la experiencia. La interfaz se dibuja solo a partir de la fase.
///
/// Transiciones posibles:
/// `waking → idle`, `idle → looking → idle`, `idle → listening → thinking →
/// answering → idle`. Cualquier fase salvo `waking` puede volver a `idle` por
/// una interrupción.
enum BuddyPhase {
  /// Cargando el modelo: el personaje «se despierta».
  waking,

  /// Esperando: respira y parpadea.
  idle,

  /// El ojo está abierto: visor de la cámara, cuenta atrás y foto.
  looking,

  /// La oreja escucha mientras el niño la mantiene pulsada.
  listening,

  /// El modelo está generando y todavía no hay texto.
  thinking,

  /// Hay respuesta: el texto aparece en la burbuja y el personaje habla.
  answering,
}

/// Estado inmutable de la pantalla del niño.
final class BuddyState {
  /// Crea un estado.
  const BuddyState({
    this.phase = BuddyPhase.waking,
    this.countdown,
    this.flashCount = 0,
    this.photo,
    this.answer = '',
    this.heardTranscript = '',
    this.cameraReady = false,
    this.characterLine = '',
    this.diagram,
  });

  /// Fase actual.
  final BuddyPhase phase;

  /// Número de la cuenta atrás (3, 2, 1) mientras se hace la foto.
  final int? countdown;

  /// Se incrementa con cada foto para disparar el destello.
  final int flashCount;

  /// Foto actual tal como la hizo la cámara (solo en memoria).
  final Uint8List? photo;

  /// Respuesta del modelo que se muestra en la burbuja.
  final String answer;

  /// Transcripción parcial mientras el niño habla.
  final String heardTranscript;

  /// Si la cámara ya está abierta y mostrando la vista previa.
  final bool cameraReady;

  /// Frase propia del personaje que se está diciendo (no generada por el modelo).
  final String characterLine;

  /// Diagrama que se está enseñando al niño, si el modelo pidió alguno.
  final DiagramTopic? diagram;

  /// Indica si el personaje está pensando o hablando una respuesta.
  bool get isBusy => phase == BuddyPhase.thinking || phase == BuddyPhase.answering;

  /// Copia con los campos indicados cambiados.
  ///
  /// [countdown], [photo] y [diagram] se pasan como función para poder ponerlos a `null`.
  BuddyState copyWith({
    BuddyPhase? phase,
    int? Function()? countdown,
    int? flashCount,
    Uint8List? Function()? photo,
    String? answer,
    String? heardTranscript,
    bool? cameraReady,
    String? characterLine,
    DiagramTopic? Function()? diagram,
  }) => BuddyState(
    phase: phase ?? this.phase,
    countdown: countdown != null ? countdown() : this.countdown,
    flashCount: flashCount ?? this.flashCount,
    photo: photo != null ? photo() : this.photo,
    answer: answer ?? this.answer,
    heardTranscript: heardTranscript ?? this.heardTranscript,
    cameraReady: cameraReady ?? this.cameraReady,
    characterLine: characterLine ?? this.characterLine,
    diagram: diagram != null ? diagram() : this.diagram,
  );
}

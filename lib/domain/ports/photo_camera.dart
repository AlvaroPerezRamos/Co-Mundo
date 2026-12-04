// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-11-17
// Versión: 1.0.0
// Descripción: Contrato de la cámara.

/// Contrato de la cámara.
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../models/permission_outcome.dart';

/// Cámara trasera del móvil (el ojo del personaje).
abstract interface class PhotoCamera {
  /// Indica si la cámara está abierta y lista para hacer fotos.
  bool get isReady;

  /// Comprueba el permiso de cámara y lo pide si hace falta.
  Future<PermissionOutcome> ensurePermission();

  /// Abre la cámara trasera.
  Future<void> open();

  /// Construye la vista previa de la cámara, o `null` si no está lista.
  ///
  /// Devolver un widget evita que la interfaz dependa del plugin de cámara.
  Widget? buildPreview();

  /// Hace la foto y devuelve los bytes JPEG. Ningún fichero queda en disco.
  Future<Uint8List> takePhoto();

  /// Cierra la cámara.
  Future<void> close();

  /// Borra los ficheros temporales que hayan quedado de sesiones anteriores.
  Future<void> purgeTemporaryFiles();

  /// Libera los recursos de la cámara.
  Future<void> dispose();
}

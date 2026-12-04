// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-03
// Versión: 1.0.0
// Descripción: Contrato de la galería de fotos del móvil.

/// Contrato de la galería de fotos del móvil.
library;

import 'dart:typed_data';

/// Foto elegida de la galería.
final class LibraryPhoto {
  /// Crea una foto.
  const LibraryPhoto({required this.name, required this.bytes});

  /// Nombre del fichero, solo para identificarla en la prueba.
  final String name;

  /// Bytes de la imagen (JPEG).
  final Uint8List bytes;
}

/// Galería del móvil.
///
/// Solo la usa la prueba con fotos del diagnóstico: el niño hace las fotos
/// siempre con la cámara.
abstract interface class PhotoLibrary {
  /// Abre el selector de fotos del sistema y devuelve hasta [maxPhotos], en el
  /// orden en que se eligieron. Devuelve una lista vacía si se cancela.
  Future<List<LibraryPhoto>> pickPhotos({required int maxPhotos});
}

// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-03
// Versión: 1.0.0
// Descripción: Galería del móvil con el selector de fotos del sistema.

/// Galería del móvil con el selector de fotos del sistema.
library;

import 'package:image_picker/image_picker.dart';

import '../../domain/ports/photo_library.dart';
import 'temporary_files.dart';

/// Implementación de [PhotoLibrary] con `image_picker`.
///
/// En Android usa el selector de fotos del sistema, que no pide permiso de
/// almacenamiento. El plugin copia cada foto elegida a la caché de la app: la
/// copia se borra en cuanto se leen sus bytes, para que no quede en disco.
class ImagePickerPhotoLibrary implements PhotoLibrary {
  final ImagePicker _imagePicker = ImagePicker();

  /// Lado máximo de la copia que entrega el plugin. La foto se recorta después
  /// a 512 × 512, así que más resolución solo gasta memoria; además el plugin
  /// la entrega siempre en JPEG, aunque el original sea HEIC.
  static const double _maxSidePixels = 1600;

  /// Calidad JPEG de la copia.
  static const int _jpegQuality = 90;

  @override
  Future<List<LibraryPhoto>> pickPhotos({required int maxPhotos}) async {
    final pickedFiles = await _imagePicker.pickMultiImage(
      limit: maxPhotos,
      maxWidth: _maxSidePixels,
      maxHeight: _maxSidePixels,
      imageQuality: _jpegQuality,
      requestFullMetadata: false,
    );
    final photos = <LibraryPhoto>[];
    for (final pickedFile in pickedFiles.take(maxPhotos)) {
      try {
        photos.add(LibraryPhoto(name: pickedFile.name, bytes: await pickedFile.readAsBytes()));
      } finally {
        await TemporaryFiles.deleteQuietly(pickedFile.path);
      }
    }
    return photos;
  }
}

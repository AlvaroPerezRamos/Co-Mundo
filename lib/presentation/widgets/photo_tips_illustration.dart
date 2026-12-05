// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-05
// Versión: 1.0.0
// Descripción: Dibujo del tutorial que enseña cómo hacer una foto que el modelo reconozca bien.

/// Dibujo del tutorial que enseña cómo hacer una foto que el modelo reconozca bien.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Ejemplos de foto: una buena arriba y, debajo, tres que conviene evitar.
///
/// La foto buena tiene un solo objeto, centrado, con luz y desde cerca. Las
/// malas son las que más confundían al modelo en la prueba con fotos: poca
/// luz, muchas cosas a la vez (habla del fondo y no de lo principal) y el
/// objeto muy lejos. Los dibujos no llevan texto: las etiquetas llegan ya
/// traducidas. Las fuentes SVG están en `design/tutorial/`.
class PhotoTipsIllustration extends StatelessWidget {
  /// Crea el dibujo con las etiquetas ya traducidas.
  const PhotoTipsIllustration({
    super.key,
    required this.goodLabel,
    required this.darkLabel,
    required this.clutteredLabel,
    required this.farLabel,
  });

  /// Foto buena: un solo objeto, centrado y con luz.
  static const String goodPhotoAsset = 'assets/tutorial/good_photo.png';

  /// Foto con poca luz.
  static const String darkPhotoAsset = 'assets/tutorial/dark_photo.png';

  /// Foto con muchas cosas y el objeto cortado.
  static const String clutteredPhotoAsset = 'assets/tutorial/cluttered_photo.png';

  /// Foto con el objeto muy lejos.
  static const String farPhotoAsset = 'assets/tutorial/far_photo.png';

  /// Todos los dibujos que usa, para comprobar en los tests que existen.
  static const List<String> assetPaths = [goodPhotoAsset, darkPhotoAsset, clutteredPhotoAsset, farPhotoAsset];

  /// Etiqueta de la foto buena («Así sí»).
  final String goodLabel;

  /// Etiqueta de la foto con poca luz.
  final String darkLabel;

  /// Etiqueta de la foto con muchas cosas.
  final String clutteredLabel;

  /// Etiqueta de la foto con el objeto lejos.
  final String farLabel;

  @override
  Widget build(BuildContext context) {
    // Se reduce si no cabe en el hueco del dibujo del tutorial.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PhotoTile(assetPath: goodPhotoAsset, isGood: true, label: goodLabel, width: 150),
          const SizedBox(height: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PhotoTile(assetPath: darkPhotoAsset, isGood: false, label: darkLabel, width: 90),
              const SizedBox(width: 12),
              _PhotoTile(assetPath: clutteredPhotoAsset, isGood: false, label: clutteredLabel, width: 90),
              const SizedBox(width: 12),
              _PhotoTile(assetPath: farPhotoAsset, isGood: false, label: farLabel, width: 90),
            ],
          ),
        ],
      ),
    );
  }
}

/// Una foto de ejemplo con su marca (✓ o ✗) y su etiqueta.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.assetPath, required this.isGood, required this.label, required this.width});

  /// Verde de la marca de la foto buena.
  static const Color _goodColor = Color(0xFF5AAE5F);

  /// Proporción de los dibujos (400 × 300).
  static const double _aspectRatio = 4 / 3;

  final String assetPath;
  final bool isGood;
  final String label;
  final double width;

  @override
  Widget build(BuildContext context) {
    final badgeSize = width * 0.26;
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(width * 0.08),
                child: Image.asset(assetPath, width: width, height: width / _aspectRatio, fit: BoxFit.cover),
              ),
              Positioned(
                right: -badgeSize * 0.3,
                top: -badgeSize * 0.3,
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    color: isGood ? _goodColor : Palette.stop,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(
                    isGood ? Icons.check_rounded : Icons.close_rounded,
                    color: Colors.white,
                    size: badgeSize * 0.7,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: isGood ? 16 : 13, fontWeight: FontWeight.w800, color: Palette.ink),
          ),
        ],
      ),
    );
  }
}

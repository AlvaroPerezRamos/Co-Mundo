/// Zona de una imagen donde se ha detectado una cara.
library;

/// Rectángulo de una cara, en coordenadas relativas al tamaño de la imagen.
///
/// Los valores van de 0 a 1 para que el dominio no dependa de la resolución
/// ni de la librería de detección.
final class FaceRegion {
  /// Crea una región. Los valores pueden salirse de [0, 1] si la cara está
  /// cortada por el borde; quien la use debe recortarla a la imagen.
  const FaceRegion({required this.left, required this.top, required this.width, required this.height});

  /// Distancia desde el borde izquierdo, entre 0 y 1.
  final double left;

  /// Distancia desde el borde superior, entre 0 y 1.
  final double top;

  /// Anchura relativa, entre 0 y 1.
  final double width;

  /// Altura relativa, entre 0 y 1.
  final double height;
}

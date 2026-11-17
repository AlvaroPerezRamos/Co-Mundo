import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Prepara la foto para LFM2.5-VL: recorte cuadrado centrado (lo mismo que el
/// peque veía dentro de la pupila redonda) a 512×512, la entrada nativa del
/// modelo. Así el runtime no la deforma al redimensionar y la decodificación
/// pesada la hace el motor nativo de Flutter, no Dart.
Future<Uint8List> prepareForVision(Uint8List jpeg, {int size = 512}) async {
  final codec = await ui.instantiateImageCodec(jpeg); // aplica la rotación EXIF
  final frame = await codec.getNextFrame();
  final src = frame.image;
  final side = math.min(src.width, src.height).toDouble();
  final srcRect = Rect.fromLTWH((src.width - side) / 2, (src.height - side) / 2, side, side);

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImageRect(
    src,
    srcRect,
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final out = await recorder.endRecording().toImage(size, size);
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  src.dispose();
  out.dispose();
  codec.dispose();
  return png!.buffer.asUint8List();
}

typedef Rect = ui.Rect;

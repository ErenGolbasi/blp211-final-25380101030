// DENEME: şişe gibi silindir üzerindeki yazıyı okumadan önce düzleştirir.
// Kameradan bakınca silindirin kenarlarındaki yazı yatayda sıkışır; burada
// her sütun silindir üzerindeki gerçek yerine taşınır.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Ortadan iki yana en çok bu açıya kadar açılır; daha ötesi okunamayacak kadar ezik.
const maxAngle = 70 * math.pi / 180;

/// Düz resimdeki [u] sütununun fotoğraftaki yatay konumu.
/// [centerX] silindirin fotoğraftaki orta çizgisi, [radius] yarıçapı (piksel).
double sourceX(double u, {required double centerX, required double radius}) {
  final outWidth = 2 * radius * maxAngle;
  final angle = (u - outWidth / 2) / radius;
  return centerX + radius * math.sin(angle);
}

/// Fotoğrafı düzleştirip PNG olarak döndürür. [radiusFraction]: silindirin
/// yarıçapı / fotoğraf genişliği (kılavuz çizgiler %10 ve %90'da ise 0.4).
Future<Uint8List> unwrapCylinder(
  Uint8List photo, {
  required double radiusFraction,
}) async {
  final codec = await ui.instantiateImageCodec(photo);
  final image = (await codec.getNextFrame()).image;
  final radius = image.width * radiusFraction;
  final outWidth = 2 * radius * maxAngle;
  final height = image.height.toDouble();

  // Resim dikey şeritlere bölünür; her şerit fotoğraftaki karşılığından boyanır.
  const strips = 80;
  final positions = <ui.Offset>[];
  final sources = <ui.Offset>[];
  for (var i = 0; i <= strips; i++) {
    final u = outWidth * i / strips;
    final x = sourceX(u, centerX: image.width / 2, radius: radius);
    positions.addAll([ui.Offset(u, 0), ui.Offset(u, height)]);
    sources.addAll([ui.Offset(x, 0), ui.Offset(x, height)]);
  }

  final identity = Float64List(16);
  identity[0] = identity[5] = identity[10] = identity[15] = 1;
  final paint = ui.Paint()
    ..shader = ui.ImageShader(
      image,
      ui.TileMode.clamp,
      ui.TileMode.clamp,
      identity,
      filterQuality: ui.FilterQuality.high,
    );
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawVertices(
    ui.Vertices(
      ui.VertexMode.triangleStrip,
      positions,
      textureCoordinates: sources,
    ),
    ui.BlendMode.srcOver,
    paint,
  );
  final flat = await recorder.endRecording().toImage(
    outWidth.round(),
    image.height,
  );
  final data = await flat.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  flat.dispose();
  return data!.buffer.asUint8List();
}

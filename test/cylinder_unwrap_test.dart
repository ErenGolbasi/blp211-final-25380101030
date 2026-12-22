// Silindir düzleştirme hesabı (deneme kodu).
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/services/cylinder_unwrap.dart';

// Düz renkli küçük bir PNG üretir.
Future<Uint8List> makePng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  const radius = 400.0;
  const center = 500.0;
  const outWidth = 2 * radius * maxAngle;

  double x(double u) => sourceX(u, centerX: center, radius: radius);

  test('orta sütun fotoğrafın ortasından gelir', () {
    expect(x(outWidth / 2), closeTo(center, 0.001));
  });

  test('kenar sütunlar silindirin 70 derecesinden gelir', () {
    final edge = radius * math.sin(maxAngle);
    expect(x(0), closeTo(center - edge, 0.001));
    expect(x(outWidth), closeTo(center + edge, 0.001));
  });

  test('kenarda sıkışan yazı açılır: aynı genişlik daha az pikselden gelir', () {
    final middle = x(outWidth / 2 + 10) - x(outWidth / 2 - 10);
    final edge = x(outWidth) - x(outWidth - 20);
    expect(edge, lessThan(middle * 0.5));
  });

  testWidgets('düzleştirilmiş resim beklenen boyutta', (tester) async {
    await tester.runAsync(() async {
      final flat = await unwrapCylinder(
        await makePng(100, 60),
        radiusFraction: 0.4,
      );
      final codec = await ui.instantiateImageCodec(flat);
      final image = (await codec.getNextFrame()).image;
      expect(image.width, (2 * 40 * maxAngle).round());
      expect(image.height, 60);
    });
  });
}

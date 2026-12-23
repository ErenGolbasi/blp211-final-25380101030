// Kırpma hesabı: çerçevenin tutulması, sürüklenmesi ve resmin kesilmesi.
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/services/photo_crop.dart';

const _bounds = Size(300, 400);
const _frame = Rect.fromLTRB(50, 100, 250, 300);

// Sol yarısı kırmızı, sağ yarısı mavi resim.
Future<Image> _twoColors(int width, int height) {
  final recorder = PictureRecorder();
  final half = width / 2;
  Canvas(recorder)
    ..drawRect(
      Rect.fromLTWH(0, 0, half, height.toDouble()),
      Paint()..color = const Color(0xFFFF0000),
    )
    ..drawRect(
      Rect.fromLTWH(half, 0, half, height.toDouble()),
      Paint()..color = const Color(0xFF0000FF),
    );
  return recorder.endRecording().toImage(width, height);
}

Future<Uint8List> _png(Image image) async =>
    (await image.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List();

void main() {
  group('çerçeve nereden tutuldu', () {
    test('köşe iki kenarı birden tutar', () {
      final grip = gripAt(_frame, const Offset(55, 95))!;
      expect(
        (grip.left, grip.top, grip.right, grip.bottom),
        (true, true, false, false),
      );
    });

    test('kenarın ortası yalnız o kenarı tutar', () {
      final grip = gripAt(_frame, const Offset(245, 200))!;
      expect(
        (grip.left, grip.top, grip.right, grip.bottom),
        (false, false, true, false),
      );
    });

    test('ortası çerçeveyi taşır, uzağı hiçbir şey tutmaz', () {
      expect(gripAt(_frame, const Offset(150, 200))!.isMove, isTrue);
      expect(gripAt(_frame, const Offset(150, 390)), isNull);
    });

    test('küçük çerçevede de ortadan taşınabilir', () {
      const small = Rect.fromLTWH(100, 100, 56, 56);
      expect(gripAt(small, small.center)!.isMove, isTrue);
    });
  });

  group('sürükleme', () {
    Rect drag(Offset from, Offset delta, [Rect frame = _frame]) =>
        dragCrop(frame, gripAt(frame, from)!, delta, bounds: _bounds);

    test('köşe karşı köşeyi oynatmadan küçültür', () {
      expect(
        drag(_frame.topLeft, const Offset(20, 30)),
        const Rect.fromLTRB(70, 130, 250, 300),
      );
    });

    test('fotoğrafın dışına çıkmaz', () {
      expect(
        drag(_frame.bottomRight, const Offset(900, 900)),
        const Rect.fromLTRB(50, 100, 300, 400),
      );
      expect(
        drag(_frame.center, const Offset(-900, 900)),
        const Rect.fromLTRB(0, 200, 200, 400),
      );
    });

    test('en küçük boyun altına inmez, ters dönmez', () {
      final result = drag(_frame.topLeft, const Offset(900, 900));
      expect(result.size, const Size(minCropSize, minCropSize));
      expect(result.bottomRight, _frame.bottomRight);
    });

    test('çok ince fotoğrafta hata vermez', () {
      const thin = Size(300, 20);
      final frame = dragCrop(
        Offset.zero & thin,
        const CropGrip(top: true, right: true),
        const Offset(-50, 10),
        bounds: thin,
      );
      expect(frame, const Rect.fromLTRB(0, 0, 250, 20));
    });
  });

  testWidgets('yalnız çerçevenin içi kesilir', (tester) async {
    await tester.runAsync(() async {
      final bytes = await cropPhoto(
        await _twoColors(200, 100),
        const Rect.fromLTRB(0.5, 0, 1, 0.5),
      );
      final image = await decodePhoto(bytes);
      expect((image.width, image.height), (100, 50));
      final pixels = (await image.toByteData())!;
      expect(pixels.getUint32(0), 0x0000FFFF); // RGBA: mavi
      expect(pixels.getUint32(pixels.lengthInBytes - 4), 0x0000FFFF);
    });
  });

  testWidgets('çok büyük fotoğraf oranı korunarak küçültülür', (tester) async {
    await tester.runAsync(() async {
      final image = await decodePhoto(await _png(await _twoColors(6000, 60)));
      expect(image.width, maxPhotoSide);
      expect(image.height, closeTo(41, 1));
    });
  });
}

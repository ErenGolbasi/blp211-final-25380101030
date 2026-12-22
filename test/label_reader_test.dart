// Kare okuma: bir karedeki hata diğer okumaları götürmez, fotoğraflar silinir.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/services/label_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ML Kit yerine sahte kanal: dosya adında "bozuk" geçen kare hata verir.
  const channel = MethodChannel('google_mlkit_text_recognizer');
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('okibi_reader');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method != 'vision#startTextRecognizer') return null;
          final image = (call.arguments as Map)['imageData'] as Map;
          final path = image['path'] as String;
          if (path.contains('bozuk')) throw PlatformException(code: 'ocr');
          final text = path.contains('bos') ? '' : 'İçindekiler: tuz';
          return {'text': text, 'blocks': <Object>[]};
        });
  });

  tearDown(() => dir.deleteSync(recursive: true));

  // Geçici klasöre sahte (resim olmayan) kare dosyaları yazar.
  LabelPhoto photo(List<String> names, {bool isRound = false}) {
    final paths = [for (final name in names) '${dir.path}/$name'];
    for (final path in paths) {
      File(path).writeAsBytesSync([1, 2, 3]);
    }
    return LabelPhoto(paths, isRound: isRound);
  }

  test('bir kare hata verse de diğer okumalar kalır', () async {
    final texts = await MlKitLabelReader().readTexts(
      photo(['a.jpg', 'bozuk.jpg', 'c.jpg']),
    );
    expect(texts, ['İçindekiler: tuz', 'İçindekiler: tuz']);
    expect(dir.listSync(), isEmpty);
  });

  test('düzleştirme hata verse de kare okumaları kalır', () async {
    final texts = await MlKitLabelReader().readTexts(
      photo(['a.jpg', 'b.jpg'], isRound: true),
    );
    expect(texts, ['İçindekiler: tuz', 'İçindekiler: tuz']);
    expect(dir.listSync(), isEmpty);
  });

  test('hiç yazı okunamadıysa hata yukarı gider', () async {
    for (final names in [
      ['bozuk.jpg', 'bozuk2.jpg'],
      ['bos.jpg', 'bozuk.jpg'],
    ]) {
      await expectLater(
        MlKitLabelReader().readTexts(photo(names)),
        throwsA(isA<PlatformException>()),
      );
      expect(dir.listSync(), isEmpty);
    }
  });
}

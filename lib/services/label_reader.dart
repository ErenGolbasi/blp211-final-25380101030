// Etiket fotoğrafını çeker ve içindeki yazıyı okur (OCR).
// Testlerde `LabelReader.instance` sahte bir okuyucuyla değiştirilir.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../screens/label_camera_screen.dart';
import '../widgets/night_only.dart';
import 'cylinder_unwrap.dart';

/// Tek deklanşörle çekilen kareler. [isRound]: yuvarlak paket (düzleştirilir).
class LabelPhoto {
  const LabelPhoto(this.paths, {this.isRound = false});
  final List<String> paths;
  final bool isRound;

  /// Kare dosyalarını cihazdan siler.
  void delete() {
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    }
  }
}

abstract class LabelReader {
  static LabelReader instance = MlKitLabelReader();

  // Fotoğraf çeker; kullanıcı vazgeçerse null döner.
  Future<LabelPhoto?> takePhoto(BuildContext context);

  // Her karedeki yazıyı ayrı ayrı döndürür ve fotoğraf dosyalarını siler.
  // Bir kare okunamazsa diğerleri yine döner.
  Future<List<String>> readTexts(LabelPhoto photo);
}

class MlKitLabelReader implements LabelReader {
  // Okibi'nin kendi kamera ekranını açar; geri dönülürse null gelir.
  @override
  Future<LabelPhoto?> takePhoto(BuildContext context) {
    return Navigator.of(context).push<LabelPhoto>(
      MaterialPageRoute(
        builder: (_) => const NightOnly(child: LabelCameraScreen()),
      ),
    );
  }

  @override
  Future<List<String>> readTexts(LabelPhoto photo) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final flatPath = '${photo.paths.first}.flat.png';
    try {
      final texts = <String>[];
      Object? failure; // son hata; yalnız hiç yazı okunamazsa yukarı gider
      for (final path in photo.paths) {
        try {
          texts.add(await _read(recognizer, path));
        } catch (e) {
          failure = e;
        }
      }
      // Yuvarlak pakette ilk kare bir de düzleştirilip okunur.
      if (photo.isRound) {
        try {
          final flat = await unwrapCylinder(
            await File(photo.paths.first).readAsBytes(),
            radiusFraction: 0.4,
          );
          await File(flatPath).writeAsBytes(flat);
          texts.add(await _read(recognizer, flatPath));
        } catch (e) {
          failure = e;
        }
      }
      if (failure != null && texts.every((text) => text.isEmpty)) throw failure;
      return texts;
    } finally {
      // Hata olsa da kaynağı kapat, fotoğrafları cihazda bırakma.
      await recognizer.close();
      photo.delete();
      LabelPhoto([flatPath]).delete();
    }
  }

  Future<String> _read(TextRecognizer recognizer, String path) async {
    final recognized = await recognizer.processImage(
      InputImage.fromFilePath(path),
    );
    return recognized.text;
  }
}

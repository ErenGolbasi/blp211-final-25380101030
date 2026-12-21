// Etiket fotoğrafını çeker ve içindeki yazıyı okur (OCR).
// Testlerde `LabelReader.instance` sahte bir okuyucuyla değiştirilir.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../screens/label_camera_screen.dart';

abstract class LabelReader {
  static LabelReader instance = MlKitLabelReader();

  // Fotoğraf çeker; kullanıcı vazgeçerse null döner.
  Future<String?> takePhoto(BuildContext context);

  // Fotoğraftaki yazıyı döndürür ve fotoğraf dosyasını siler.
  Future<String> readText(String photoPath);
}

class MlKitLabelReader implements LabelReader {
  // Okibi'nin kendi kamera ekranını açar; geri dönülürse null gelir.
  @override
  Future<String?> takePhoto(BuildContext context) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const LabelCameraScreen()),
    );
  }

  @override
  Future<String> readText(String photoPath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final input = InputImage.fromFilePath(photoPath);
      final recognized = await recognizer.processImage(input);
      return recognized.text;
    } finally {
      // Hata olsa da kaynağı kapat, fotoğrafı cihazda bırakma.
      await recognizer.close();
      final file = File(photoPath);
      if (file.existsSync()) file.deleteSync();
    }
  }
}

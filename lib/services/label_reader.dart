// Etiket fotoğrafını çeker ve içindeki yazıyı okur (OCR).
// Testlerde `LabelReader.instance` sahte bir okuyucuyla değiştirilir.

import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

abstract class LabelReader {
  static LabelReader instance = MlKitLabelReader();

  // Fotoğraf çeker; kullanıcı vazgeçerse null döner.
  Future<String?> takePhoto();

  // Fotoğraftaki yazıyı döndürür ve fotoğraf dosyasını siler.
  Future<String> readText(String photoPath);
}

class MlKitLabelReader implements LabelReader {
  @override
  Future<String?> takePhoto() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2000,
      imageQuality: 90,
    );
    return photo?.path;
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

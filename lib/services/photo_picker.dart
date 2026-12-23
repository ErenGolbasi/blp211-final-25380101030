// Galeriden fotoğraf seçtirir. Testlerde `PhotoPicker.instance` sahtesiyle
// değiştirilir.

import 'package:image_picker/image_picker.dart';

import 'label_reader.dart';

abstract class PhotoPicker {
  static PhotoPicker instance = GalleryPhotoPicker();

  /// Seçilen fotoğrafın geçici kopyasının yolu; vazgeçilirse null.
  /// Galerideki asıl dosya değil, kopyası döner; silmek güvenlidir.
  Future<String?> pick();

  /// Galeri açıkken Android uygulamayı kapattıysa sahipsiz kalan kopyayı siler.
  Future<void> deleteLost();
}

class GalleryPhotoPicker implements PhotoPicker {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<String?> pick() async {
    final photo = await _picker.pickImage(
      source: ImageSource.gallery,
      // Konum gibi ek bilgiler ve iPhone'da galeri izni istenmez.
      requestFullMetadata: false,
    );
    return photo?.path;
  }

  @override
  Future<void> deleteLost() async {
    try {
      final lost = await _picker.retrieveLostData();
      LabelPhoto([for (final file in lost.files ?? []) file.path]).delete();
    } catch (_) {
      // Yalnız Android'de vardır; başka yerde yapacak bir şey yok.
    }
  }
}

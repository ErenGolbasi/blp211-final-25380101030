// Sonuç kartını telefonun paylaşma penceresine verir (SPEC 1.19).
// Testlerde sahtesi kullanılır.

import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../models/result_status.dart';
import '../models/scan_record.dart';
import 'record_check.dart';

/// Bu sonuç paylaşılabilir mi? Başkasını yanıltacak yeşil paylaşılmaz.
bool canShare(ScanRecord record, StaleReason? stale) {
  if (stale != null) return false;
  final checked = record.checkedFor;
  // Eski kayıtta neye bakıldığı bilinmez; uyarı yine de paylaşılabilir.
  if (checked == null) return record.status != ResultStatus.safe;
  return checked.isNotEmpty;
}

abstract class ResultSharer {
  static ResultSharer instance = PhoneResultSharer();

  Future<void> share(Uint8List png, String text);
}

class PhoneResultSharer implements ResultSharer {
  @override
  Future<void> share(Uint8List png, String text) async {
    // Kartta sağlıkla ilgili bilgi olabilir: dosya telefonda kalmasın diye
    // kendimiz yazıp paylaşma bitince sileriz.
    final folder = await Directory.systemTemp.createTemp('paylas');
    try {
      final file = File('${folder.path}/okibi-sonuc.png');
      await file.writeAsBytes(png);
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          files: [XFile(file.path, mimeType: 'image/png')],
        ),
      );
    } finally {
      await folder.delete(recursive: true);
    }
  }
}

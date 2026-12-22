// Geçmişteki tek tarama kaydı: ekranda görülen sonucun kopyası.
// Saf Dart; Flutter'a bağlı değil.

import 'dart:convert';

import 'result_status.dart';

/// Tarama nereden geldi: etiket fotoğrafı ya da barkod.
enum ScanSource { label, barcode }

class ScanRecord {
  const ScanRecord({
    this.id,
    required this.createdAt,
    required this.source,
    this.productName,
    required this.status,
    required this.reasons,
    this.claims = const [],
    this.footnotes = const [],
  });

  /// Veritabanının verdiği numara; henüz kaydedilmemişse null.
  final int? id;

  final DateTime createdAt;
  final ScanSource source;

  /// Barkoddan gelen ya da kullanıcının yazdığı ürün adı; yoksa null.
  final String? productName;

  final ResultStatus status;

  /// Sonuç sayfasındaki neden satırları.
  final List<String> reasons;

  /// Etiketin "içermez" dediği maddeler.
  final List<String> claims;

  /// Sonuç sayfasının altındaki kaynak ve çeviri notları.
  final List<String> footnotes;

  /// Numarası ya da adı değiştirilmiş kopya.
  ScanRecord copyWith({int? id, String? productName}) => ScanRecord(
    id: id ?? this.id,
    createdAt: createdAt,
    source: source,
    productName: productName ?? this.productName,
    status: status,
    reasons: reasons,
    claims: claims,
    footnotes: footnotes,
  );

  /// Üç listeyi `findings` sütununa yazılacak JSON metnine çevirir.
  String toSnapshot() => jsonEncode({
    'reasons': reasons,
    'claims': claims,
    'footnotes': footnotes,
  });

  /// `scans` tablosunun bir satırından kayıt üretir; satır bozuksa null.
  static ScanRecord? fromRow(Map<String, Object?> row) {
    try {
      final snapshot =
          jsonDecode(row['findings'] as String) as Map<String, dynamic>;
      // List<String>.from: listede yazı olmayan bir öğe varsa hata verir.
      return ScanRecord(
        id: row['id'] as int?,
        createdAt: DateTime.parse(row['created_at'] as String),
        source: ScanSource.values.byName(row['source'] as String),
        productName: row['product_name'] as String?,
        status: ResultStatus.values.byName(row['status'] as String),
        reasons: List<String>.from(snapshot['reasons'] as List),
        claims: List<String>.from(snapshot['claims'] as List),
        footnotes: List<String>.from(snapshot['footnotes'] as List),
      );
    } catch (_) {
      // Bozuk satır listeyi bozmasın; o satır atlanır.
      return null;
    }
  }
}

// Geçmişteki tek tarama kaydı: ekranda görülen sonucun kopyası.
// Saf Dart; Flutter'a bağlı değil.

import 'result_status.dart';
import 'sensitivity.dart';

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
    this.checkedFor,
    this.foundFor,
    this.barcode,
    this.favorite = false,
    this.speech,
  });

  /// Hesaptaki kayıt numarası; henüz kaydedilmemişse null.
  final String? id;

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

  /// Tarama anında seçili hassasiyetler; SPEC 1.14 öncesi kayıtta null.
  final List<String>? checkedFor;

  /// Uyarı veren hassasiyetler (İstatistik için); SPEC 1.16 öncesi kayıtta null.
  final List<String>? foundFor;

  /// Okutulan barkod; etiket taramasında null.
  final String? barcode;

  /// Güvenli ürünlerim'de mi?
  final bool favorite;

  /// Sesli okunacak cümlelerin kimlikleri; SPEC 1.18 öncesi kayıtta null.
  final List<String>? speech;

  /// Numarası, adı ya da favori işareti değiştirilmiş kopya.
  ScanRecord copyWith({String? id, String? productName, bool? favorite}) =>
      ScanRecord(
        id: id ?? this.id,
        createdAt: createdAt,
        source: source,
        productName: productName ?? this.productName,
        status: status,
        reasons: reasons,
        claims: claims,
        footnotes: footnotes,
        checkedFor: checkedFor,
        foundFor: foundFor,
        barcode: barcode,
        favorite: favorite ?? this.favorite,
        speech: speech,
      );

  /// Hesaba yazılacak alanlar. Okunan ham metin saklanmaz (KVKK).
  Map<String, Object?> toMap() => {
    // Milisaniye: saat dilimi değişse de sıralama ve saat doğru kalır.
    'createdAt': createdAt.millisecondsSinceEpoch,
    'source': source.name,
    'productName': productName,
    'status': status.name,
    'reasons': reasons,
    'claims': claims,
    'footnotes': footnotes,
    'checkedFor': checkedFor,
    'foundFor': foundFor,
    'barcode': barcode,
    'favorite': favorite,
    'speech': speech,
  };

  /// Hesaptaki bir belgeden kayıt üretir; belge bozuksa null.
  static ScanRecord? fromMap(String id, Map<String, Object?> data) {
    try {
      final checkedFor = data['checkedFor'] as List?;
      final foundFor = data['foundFor'] as List?;
      final speech = data['speech'] as List?;
      // List<String>.from: listede yazı olmayan bir öğe varsa hata verir.
      return ScanRecord(
        id: id,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          data['createdAt'] as int,
        ),
        source: ScanSource.values.byName(data['source'] as String),
        productName: data['productName'] as String?,
        status: ResultStatus.values.byName(data['status'] as String),
        reasons: List<String>.from(data['reasons'] as List),
        claims: List<String>.from(data['claims'] as List),
        footnotes: List<String>.from(data['footnotes'] as List),
        checkedFor: checkedFor == null
            ? null
            : expandLegacyIds(checkedFor.cast<String>()).toList(),
        foundFor: foundFor == null ? null : List<String>.from(foundFor),
        barcode: data['barcode'] as String?,
        favorite: data['favorite'] as bool? ?? false,
        speech: speech == null ? null : List<String>.from(speech),
      );
    } catch (_) {
      // Bozuk belge listeyi bozmasın; o kayıt atlanır.
      return null;
    }
  }
}

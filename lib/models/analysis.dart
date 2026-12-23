// Analiz sonucunun modelleri: bulgu türü, tek bulgu ve toplam sonuç.
// Saf Dart; Flutter'a bağlı değil.

import 'result_status.dart';

/// Bulgunun türü: kesin (kırmızı), iz miktarı (sarı) ya da şüpheli (sarı).
// unclear: OCR'ın bozuk okuduğu, alerjen olabilecek kelime (yalnız etiket fotoğrafında).
enum FindingKind { definite, trace, suspicious, unclear }

/// Metinde bulunan tek bir eşleşme.
class Finding {
  const Finding(this.sensitivityId, this.kind, this.matchedText);

  /// Hangi hassasiyetle ilgili, ör. "gluten".
  final String sensitivityId;

  final FindingKind kind;

  /// Metindeki (küçük harfe çevrilmiş) orijinal kelimeler, ör. "buğday unu".
  final String matchedText;

  @override
  bool operator ==(Object other) =>
      other is Finding &&
      other.sensitivityId == sensitivityId &&
      other.kind == kind &&
      other.matchedText == matchedText;

  @override
  int get hashCode => Object.hash(sensitivityId, kind, matchedText);

  @override
  String toString() => 'Finding($sensitivityId, $kind, $matchedText)';
}

/// Bir metnin analiz sonucu.
class AnalysisResult {
  const AnalysisResult({
    required this.status,
    required this.findings,
    required this.unreadable,
    required this.noSensitivitiesSelected,
    this.freeClaims = const [],
    this.unverified = false,
  });

  final ResultStatus status;
  final List<Finding> findings;

  /// Metin okunamayacak kadar kısa mı?
  final bool unreadable;

  /// Profilde hiç hassasiyet seçilmemiş mi?
  final bool noSensitivitiesSelected;

  /// Etiketin "içermez" dediği maddeler, ör. "domuz", "koruyucu" (küçük harfli).
  /// Üreticinin beyanıdır; rengi etkilemez.
  final List<String> freeClaims;

  /// Etiketten okunan metnin gerçek bir içindekiler listesi olduğu
  /// doğrulanamadı mı? (Öyleyse sonuç yeşil olmaz.)
  final bool unverified;

  /// Uyarı veren hassasiyetler; aynı kimlik bir kez.
  List<String> get foundIds =>
      {for (final finding in findings) finding.sensitivityId}.toList();

  @override
  bool operator ==(Object other) {
    if (other is! AnalysisResult) return false;
    if (other.status != status ||
        other.unreadable != unreadable ||
        other.noSensitivitiesSelected != noSensitivitiesSelected ||
        other.unverified != unverified ||
        other.findings.length != findings.length ||
        other.freeClaims.length != freeClaims.length) {
      return false;
    }
    for (var i = 0; i < findings.length; i++) {
      if (other.findings[i] != findings[i]) return false;
    }
    for (var i = 0; i < freeClaims.length; i++) {
      if (other.freeClaims[i] != freeClaims[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        status,
        unreadable,
        noSensitivitiesSelected,
        Object.hashAll(findings),
        Object.hashAll(freeClaims),
        unverified,
      );

  @override
  String toString() =>
      'AnalysisResult($status, $findings, unreadable: $unreadable, '
      'freeClaims: $freeClaims, unverified: $unverified)';
}

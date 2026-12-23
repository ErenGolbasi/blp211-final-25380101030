// Geçmişteki yeşil sonuç hâlâ geçerli mi? (SPEC 1.14)
// Saf Dart; ekran yalnız sonucu gösterir.

import '../models/result_status.dart';
import '../models/scan_record.dart';

enum StaleReason {
  /// Profilde, taramanın bakmadığı bir hassasiyet var.
  profileChanged,

  /// Aynı barkodun daha yeni taraması sarı ya da kırmızı çıktı.
  laterScanWorse,
}

/// Yeşil kaydın neden artık güvenilir olmadığı; geçerliyse null.
/// [selected]: şimdiki hassasiyetler, okunamadıysa null (güvenli taraf: uyar).
/// [all]: hesabın bütün kayıtları.
StaleReason? staleReason(
  ScanRecord record, {
  required Set<String>? selected,
  required List<ScanRecord> all,
}) {
  // Sarı ve kırmızı zaten uyarıdır.
  if (record.status != ResultStatus.safe) return null;

  if (record.barcode != null) {
    ScanRecord newest = record;
    for (final other in all) {
      if (other.barcode == record.barcode &&
          other.createdAt.isAfter(newest.createdAt)) {
        newest = other;
      }
    }
    if (newest.status != ResultStatus.safe) return StaleReason.laterScanWorse;
  }

  if (selected == null) return StaleReason.profileChanged;
  // Eski kayıtlarda bilgi yoktur: hiçbir hassasiyete bakılmamış sayılır.
  final checked = record.checkedFor ?? const <String>[];
  return selected.every(checked.contains) ? null : StaleReason.profileChanged;
}

/// Güvenli ürünlerim'e eklenebilir mi?
bool canFavorite(ScanRecord record, StaleReason? stale) =>
    record.status == ResultStatus.safe &&
    stale == null &&
    // Hiç hassasiyet seçilmeden çıkan yeşil bir şey söylemez.
    (record.checkedFor?.isNotEmpty ?? false);

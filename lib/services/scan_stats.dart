// İstatistik hesabı: geçmiş kayıtlarından sayılar çıkarır (SPEC 1.16).
// Saf Dart; hiçbir şey saklamaz, ekran yalnız sonucu gösterir.

import '../models/result_status.dart';
import '../models/scan_record.dart';

enum StatsPeriod { all, last30Days }

/// Bir hassasiyetin kaç taramada uyarı verdiği.
class TriggerCount {
  const TriggerCount(this.id, this.count);

  final String id;
  final int count;
}

class ScanStats {
  const ScanStats({
    required this.total,
    required this.byStatus,
    required this.top,
    required this.barcodes,
    required this.favorites,
    required this.withoutDetail,
  });

  final int total;
  final Map<ResultStatus, int> byStatus;

  /// En çok uyarı veren hassasiyetler, çoktan aza.
  final List<TriggerCount> top;

  final int barcodes;
  final int favorites;

  /// Neyin uyarı verdiği yazılmamış eski sarı ve kırmızı kayıtlar.
  final int withoutDetail;

  int get labels => total - barcodes;

  int count(ResultStatus status) => byStatus[status] ?? 0;
}

const int _topLimit = 5;

/// [now] dışarıdan verilir; böylece testte tarih sabit kalır.
ScanStats computeStats(
  List<ScanRecord> records, {
  StatsPeriod period = StatsPeriod.all,
  required DateTime now,
}) {
  final start = now.subtract(const Duration(days: 30));
  final byStatus = <ResultStatus, int>{};
  final triggers = <String, int>{}; // hassasiyet kimliği → tarama sayısı
  var total = 0, barcodes = 0, favorites = 0, withoutDetail = 0;

  for (final record in records) {
    if (period == StatsPeriod.last30Days && record.createdAt.isBefore(start)) {
      continue;
    }
    total++;
    byStatus[record.status] = (byStatus[record.status] ?? 0) + 1;
    if (record.source == ScanSource.barcode) barcodes++;
    if (record.favorite) favorites++;

    final foundFor = record.foundFor;
    if (foundFor == null) {
      if (record.status != ResultStatus.safe) withoutDetail++;
      continue;
    }
    // toSet: aynı hassasiyet bir taramada bir kez sayılır.
    for (final id in foundFor.toSet()) {
      triggers[id] = (triggers[id] ?? 0) + 1;
    }
  }

  final top = [
    for (final MapEntry(key: id, value: count) in triggers.entries)
      TriggerCount(id, count),
  ];
  // Çoktan aza; eşitse kimliğe göre, yoksa sıra her açılışta değişebilir.
  top.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : a.id.compareTo(b.id);
  });

  return ScanStats(
    total: total,
    byStatus: byStatus,
    top: top.take(_topLimit).toList(),
    barcodes: barcodes,
    favorites: favorites,
    withoutDetail: withoutDetail,
  );
}

// Geçmişte ürün adına göre arama ve filtre. Saf Dart.

import '../models/result_status.dart';
import '../models/scan_record.dart';
import 'turkish_text.dart';

enum HistoryFilter { all, favorites, safe, caution, danger }

/// [query] içindeki her kelimeyi adında taşıyan ve filtreye uyan kayıtlar.
/// Sıra korunur.
List<ScanRecord> filterRecords(
  List<ScanRecord> records,
  String query,
  HistoryFilter filter,
) {
  // "Sütlü" ile "sutlu" aynı sayılır.
  String fold(String text) => foldTurkish(turkishLower(text));
  final words = fold(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);

  bool matches(ScanRecord record) {
    final name = fold(record.productName ?? '');
    return switch (filter) {
          HistoryFilter.all => true,
          HistoryFilter.favorites => record.favorite,
          HistoryFilter.safe => record.status == ResultStatus.safe,
          HistoryFilter.caution => record.status == ResultStatus.caution,
          HistoryFilter.danger => record.status == ResultStatus.danger,
        } &&
        words.every(name.contains);
  }

  return records.where(matches).toList();
}

// İstatistik hesabı (SPEC 1.16): saf Dart, ekran yok.
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/services/scan_stats.dart';

final _now = DateTime(2026, 12, 23, 12);

ScanRecord rec(
  ResultStatus status, {
  List<String>? foundFor = const [],
  ScanSource source = ScanSource.label,
  bool favorite = false,
  DateTime? at,
}) => ScanRecord(
  createdAt: at ?? _now,
  source: source,
  status: status,
  reasons: const [],
  foundFor: foundFor,
  favorite: favorite,
);

ScanStats stats(
  List<ScanRecord> records, [
  StatsPeriod period = StatsPeriod.all,
]) => computeStats(records, period: period, now: _now);

void main() {
  test('renkleri, kaynakları ve güvenli ürünleri sayar', () {
    final result = stats([
      rec(ResultStatus.safe, favorite: true),
      rec(ResultStatus.safe, source: ScanSource.barcode),
      rec(ResultStatus.caution),
      rec(ResultStatus.danger, source: ScanSource.barcode),
    ]);
    expect(result.total, 4);
    expect(result.count(ResultStatus.safe), 2);
    expect(result.count(ResultStatus.caution), 1);
    expect(result.count(ResultStatus.danger), 1);
    expect(result.labels, 2);
    expect(result.barcodes, 2);
    expect(result.favorites, 1);
  });

  test('kayıt yoksa her sayı sıfırdır', () {
    final result = stats(const []);
    expect(result.total, 0);
    expect(result.count(ResultStatus.danger), 0);
    expect(result.top, isEmpty);
  });

  test('uyarı verenler çoktan aza sıralanır, en çok beşi kalır', () {
    final result = stats([
      rec(ResultStatus.danger, foundFor: ['gluten', 'milk']),
      rec(ResultStatus.danger, foundFor: ['milk', 'own:tarçın']),
      rec(ResultStatus.caution, foundFor: ['milk', 'egg', 'soy', 'gluten']),
      rec(ResultStatus.danger, foundFor: ['sesame']),
    ]);
    expect(result.top.first.id, 'milk');
    expect(result.top.first.count, 3);
    expect(result.top[1].id, 'gluten');
    expect(result.top, hasLength(5));
  });

  test('eşit sayılarda sıra kayıt sırasına bağlı değildir', () {
    final a = rec(ResultStatus.danger, foundFor: ['soy']);
    final b = rec(ResultStatus.danger, foundFor: ['egg']);
    List<String> ids(ScanStats s) => [for (final t in s.top) t.id];
    expect(ids(stats([a, b])), ids(stats([b, a])));
  });

  test('bir kayıtta tekrar eden kimlik bir sayılır', () {
    final result = stats([
      rec(ResultStatus.danger, foundFor: ['gluten', 'gluten']),
    ]);
    expect(result.top.single.count, 1);
  });

  test('bilgisi olmayan eski uyarılar ayrıca sayılır, yeşiller sayılmaz', () {
    final result = stats([
      rec(ResultStatus.danger, foundFor: null),
      rec(ResultStatus.caution, foundFor: null),
      rec(ResultStatus.safe, foundFor: null),
      rec(ResultStatus.danger, foundFor: ['gluten']),
    ]);
    expect(result.total, 4);
    expect(result.withoutDetail, 2);
  });

  test('Son 30 gün daha eski kayıtları saymaz', () {
    final records = [
      rec(ResultStatus.safe, at: _now.subtract(const Duration(days: 29))),
      rec(ResultStatus.safe, at: _now.subtract(const Duration(days: 31))),
    ];
    expect(stats(records, StatsPeriod.last30Days).total, 1);
    expect(stats(records).total, 2);
  });

  test('analiz sonucu uyarı veren kimlikleri birer kez verir', () {
    const result = AnalysisResult(
      status: ResultStatus.danger,
      findings: [
        Finding('gluten', FindingKind.definite, 'buğday unu'),
        Finding('gluten', FindingKind.definite, 'arpa'),
        Finding('milk', FindingKind.trace, 'süt'),
      ],
      unreadable: false,
      noSensitivitiesSelected: false,
    );
    expect(result.foundIds, ['gluten', 'milk']);
  });

  test('foundFor hesaba yazılır ve okunur; eski kayıtta null kalır', () {
    final map = rec(ResultStatus.danger, foundFor: ['own:tarçın']).toMap();
    expect(ScanRecord.fromMap('1', map)!.foundFor, ['own:tarçın']);
    map.remove('foundFor');
    expect(ScanRecord.fromMap('1', map)!.foundFor, isNull);
  });

  test('ad değişince ve favori yapılınca foundFor korunur', () {
    final record = rec(ResultStatus.danger, foundFor: ['gluten']);
    expect(record.copyWith(productName: 'X').foundFor, ['gluten']);
  });

  test('kimliğin ekrandaki adı', () {
    expect(AppStrings.sensitivityLabel('gluten'), 'Gluten');
    expect(AppStrings.sensitivityLabel('own:tarçın'), 'Tarçın');
  });
}

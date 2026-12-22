// Geçmiş kaydı ve bellekteki geçmiş deposu testleri.
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/services/history_store.dart';

ScanRecord record(String name) => ScanRecord(
  createdAt: DateTime(2026, 12, 23, 14, 10),
  source: ScanSource.barcode,
  productName: name,
  status: ResultStatus.danger,
  reasons: const ['Buğday unu: gluten içerir.'],
  claims: const ['koruyucu'],
  footnotes: const ['Kaynak: Open Food Facts'],
);

// Veritabanından gelen satırın aynısı; tek tek sütunlar değiştirilebilir.
Map<String, Object?> row([Map<String, Object?> changes = const {}]) => {
  'id': 7,
  'user_id': 1,
  'created_at': '2026-12-23T14:10:00.000',
  'source': 'label',
  'product_name': null,
  'status': 'caution',
  'findings': '{"reasons":["neden"],"claims":[],"footnotes":[]}',
  'analyzed_text': null,
  ...changes,
};

void main() {
  late InMemoryHistoryStore store;

  setUp(() => store = InMemoryHistoryStore());

  Future<List<String?>> names(int userId) async => [
    for (final r in await store.list(userId)) r.productName,
  ];

  test('eklenen kayıtlar en yeni önce listelenir', () async {
    await store.add(1, record('ilk'));
    await store.add(1, record('ikinci'));

    final list = await store.list(1);
    expect(await names(1), ['ikinci', 'ilk']);
    // Her kayda ayrı bir numara verilir.
    expect(list.first.id, isNotNull);
    expect(list.first.id, isNot(list.last.id));
    expect(list.first.status, ResultStatus.danger);
    expect(list.first.reasons, ['Buğday unu: gluten içerir.']);
  });

  test('başka hesap görmez, silemez, temizleyemez', () async {
    await store.add(1, record('ilk'));
    final id = (await store.list(1)).single.id!;

    expect(await store.list(2), isEmpty);
    await store.delete(2, id);
    await store.clear(2);
    expect(await names(1), ['ilk']);
  });

  test('silme yalnız o kaydı, temizleme hepsini kaldırır', () async {
    await store.add(1, record('ilk'));
    await store.add(1, record('ikinci'));

    await store.delete(1, (await store.list(1)).first.id!);
    expect(await names(1), ['ilk']);

    await store.clear(1);
    expect(await store.list(1), isEmpty);
  });

  test('add yeni kaydın numarasını döner', () async {
    final id = await store.add(1, record('ilk'));
    expect(id, (await store.list(1)).single.id);
  });

  test('rename yalnız kendi kaydının adını değiştirir', () async {
    final id = await store.add(1, record('ilk'));
    var calls = 0;
    store.changes.addListener(() => calls++);

    await store.rename(2, id, 'başkası');
    expect(await names(1), ['ilk']);

    await store.rename(1, id, 'Kakaolu bisküvi');
    final renamed = (await store.list(1)).single;
    expect(renamed.productName, 'Kakaolu bisküvi');
    expect(renamed.id, id);
    expect(renamed.reasons, ['Buğday unu: gluten içerir.']);
    expect(calls, greaterThan(0));
  });

  test('silinen ve temizlenen kayıtlar silinenlerde saklanır', () async {
    final first = await store.add(1, record('ilk'));
    await store.add(1, record('ikinci'));

    await store.delete(2, first); // başka hesap: hiçbir şey olmaz
    expect(store.deletedRecords(1), isEmpty);

    await store.delete(1, first);
    expect(store.deletedRecords(1).map((r) => r.productName), ['ilk']);

    await store.clear(1);
    expect(await store.list(1), isEmpty);
    expect(store.deletedRecords(1).map((r) => r.productName), [
      'ilk',
      'ikinci',
    ]);
    expect(store.deletedRecords(2), isEmpty);
  });

  test('her değişiklikte dinleyiciye haber verilir', () async {
    var calls = 0;
    store.changes.addListener(() => calls++);

    await store.add(1, record('ilk'));
    await store.delete(1, (await store.list(1)).single.id!);
    await store.clear(1);

    expect(calls, 3);
  });

  test('toSnapshot ve fromRow gidiş-dönüşü (Türkçe karakter)', () {
    final original = ScanRecord(
      createdAt: DateTime(2026, 12, 23, 14, 10, 5),
      source: ScanSource.barcode,
      productName: 'Çikolatalı Gofret',
      status: ResultStatus.safe,
      reasons: const ['Süt tozu: İÇERİR; ığüşöç.'],
      claims: const ['domuz', 'koruyucu'],
      footnotes: const ['Kaynak: Open Food Facts', 'Çeviri: ML Kit'],
    );

    final read = ScanRecord.fromRow({
      'id': 3,
      'created_at': original.createdAt.toIso8601String(),
      'source': original.source.name,
      'product_name': original.productName,
      'status': original.status.name,
      'findings': original.toSnapshot(),
    })!;

    expect(read.id, 3);
    expect(read.createdAt, original.createdAt);
    expect(read.source, ScanSource.barcode);
    expect(read.productName, original.productName);
    expect(read.status, ResultStatus.safe);
    expect(read.reasons, original.reasons);
    expect(read.claims, original.claims);
    expect(read.footnotes, original.footnotes);
  });

  test('sağlam satır okunur', () {
    final read = ScanRecord.fromRow(row())!;
    expect(read.source, ScanSource.label);
    expect(read.status, ResultStatus.caution);
    expect(read.productName, isNull);
    expect(read.reasons, ['neden']);
  });

  test('bozuk satır null döner', () {
    final broken = <String, Object?>{
      'findings': 'bozuk{',
      'status': 'mor',
      'source': 'kamera',
      'created_at': 'dün',
    };
    for (final entry in broken.entries) {
      expect(
        ScanRecord.fromRow(row({entry.key: entry.value})),
        isNull,
        reason: entry.key,
      );
    }
    // JSON geçerli ama beklenen biçimde değil.
    for (final findings in [
      '[]',
      '{"reasons":[]}',
      '{"reasons":[1],"claims":[],"footnotes":[]}',
    ]) {
      expect(
        ScanRecord.fromRow(row({'findings': findings})),
        isNull,
        reason: findings,
      );
    }
  });
}

// Eski yeşil sonuç kuralı ve geçmişte arama/filtre testleri.
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/services/history_filter.dart';
import 'package:okibi/services/record_check.dart';

ScanRecord rec({
  String id = 'a',
  int day = 1,
  ResultStatus status = ResultStatus.safe,
  List<String>? checkedFor = const ['gluten'],
  String? barcode,
  String? name,
  bool favorite = false,
}) => ScanRecord(
  id: id,
  createdAt: DateTime(2026, 12, day),
  source: barcode == null ? ScanSource.label : ScanSource.barcode,
  productName: name,
  status: status,
  reasons: const [],
  checkedFor: checkedFor,
  barcode: barcode,
  favorite: favorite,
);

void main() {
  group('staleReason', () {
    StaleReason? check(
      ScanRecord record,
      Set<String>? selected, [
      List<ScanRecord> others = const [],
    ]) => staleReason(record, selected: selected, all: [record, ...others]);

    test('aynı ya da daha az hassasiyette yeşil geçerlidir', () {
      final record = rec(checkedFor: ['gluten', 'egg']);
      expect(check(record, {'gluten', 'egg'}), isNull);
      expect(check(record, {'gluten'}), isNull);
      expect(check(record, {}), isNull);
    });

    test('yeni hassasiyet eklenince eski yeşil geçersizdir', () {
      expect(check(rec(), {'gluten', 'egg'}), StaleReason.profileChanged);
    });

    test('hassasiyeti bilinmeyen eski kayıt ve okunamayan profil uyarılır', () {
      expect(
        check(rec(checkedFor: null), {'gluten'}),
        StaleReason.profileChanged,
      );
      expect(check(rec(), null), StaleReason.profileChanged);
    });

    test('sarı ve kırmızı kayıtta uyarı yoktur', () {
      for (final status in [ResultStatus.caution, ResultStatus.danger]) {
        expect(check(rec(status: status), {'egg'}), isNull);
      }
    });

    test('aynı barkodun en yeni taraması kötüyse uyarılır', () {
      final green = rec(barcode: '869', day: 5);
      final red = rec(
        id: 'b',
        barcode: '869',
        day: 6,
        status: ResultStatus.danger,
      );
      final greenAgain = rec(id: 'c', barcode: '869', day: 7);
      expect(check(green, {'gluten'}, [red]), StaleReason.laterScanWorse);
      // Listenin sırası önemli değil; en yeni tarama yine yeşilse sorun yok.
      expect(check(green, {'gluten'}, [greenAgain, red]), isNull);
      expect(check(green, {'gluten'}, [red, greenAgain]), isNull);
      // Kötü tarama daha eskiyse yeşil geçerlidir.
      expect(check(greenAgain, {'gluten'}, [red]), isNull);
    });

    test('başka barkod ve barkodsuz kayıtlar karıştırılmaz', () {
      final red = rec(id: 'b', day: 6, status: ResultStatus.danger);
      expect(check(rec(day: 5), {'gluten'}, [red]), isNull);
      expect(check(rec(barcode: '1', day: 5), {'gluten'}, [red]), isNull);
    });
  });

  test('yalnız hassasiyetle bakılmış, uyarısız yeşil favori olabilir', () {
    expect(canFavorite(rec(), null), isTrue);
    expect(canFavorite(rec(), StaleReason.profileChanged), isFalse);
    expect(canFavorite(rec(checkedFor: []), null), isFalse);
    expect(canFavorite(rec(checkedFor: null), null), isFalse);
    expect(canFavorite(rec(status: ResultStatus.caution), null), isFalse);
  });

  group('filterRecords', () {
    final milk = rec(id: 'süt', name: 'Sütlü ÇİKOLATA', favorite: true);
    final rice = rec(
      id: 'pirinç',
      name: 'PIRINÇ patlağı',
      status: ResultStatus.caution,
    );
    final noName = rec(id: 'adsız', status: ResultStatus.danger);
    final all = [milk, rice, noName];

    List<String?> ids(String query, [HistoryFilter f = HistoryFilter.all]) => [
      for (final r in filterRecords(all, query, f)) r.id,
    ];

    test('boş arama hepsini verir', () {
      expect(ids(''), ['süt', 'pirinç', 'adsız']);
      expect(ids('   '), ['süt', 'pirinç', 'adsız']);
    });

    test('Türkçe harf ve büyük-küçük harf fark etmez', () {
      expect(ids('sut'), ['süt']);
      expect(ids('çikolata'), ['süt']);
      expect(ids('CIKOLATA'), ['süt']);
      expect(ids('pirinc'), ['pirinç']);
    });

    test('yazılan her kelime geçmeli, sıra önemli değil', () {
      expect(ids('çikolata süt'), ['süt']);
      expect(ids('süt pirinç'), isEmpty);
    });

    test('filtre aramayla birlikte çalışır', () {
      expect(ids('', HistoryFilter.favorites), ['süt']);
      expect(ids('', HistoryFilter.safe), ['süt']);
      expect(ids('', HistoryFilter.caution), ['pirinç']);
      expect(ids('', HistoryFilter.danger), ['adsız']);
      expect(ids('süt', HistoryFilter.danger), isEmpty);
    });
  });
}

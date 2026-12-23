// SPEC 1.15: ayrılan ve yeni hassasiyetler, laktozsuz ürünler,
// "Kendi yasaklı maddelerim" ve eski kimliklerin çevrilmesi.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/dictionary.dart';
import 'package:okibi/models/off_product.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/models/sensitivity.dart';
import 'package:okibi/services/analyzer.dart';
import 'package:okibi/services/own_items.dart';
import 'package:okibi/services/product_evaluator.dart';
import 'package:okibi/services/reading_merger.dart';
import 'package:okibi/services/result_text.dart';
import 'package:okibi/services/translator.dart';

class _EchoTranslator implements Translator {
  @override
  Future<bool> isReady() async => true;

  @override
  Future<String> toTurkish(String text) async => text;
}

const safe = ResultStatus.safe;
const caution = ResultStatus.caution;
const danger = ResultStatus.danger;

void main() {
  final dictionary = Dictionary.parse(
    File('assets/dictionary/tr.json').readAsStringSync(),
  );
  final analyzer = Analyzer(dictionary);

  // Her satır: içindekiler, kimlik, beklenen renk.
  void table(List<(String, String, ResultStatus)> rows) {
    for (final (text, id, status) in rows) {
      final result = analyzer.analyze('İçindekiler: su, $text, tuz', {
        id,
      }, fuzzy: true);
      expect(result.status, status, reason: '$id: $text ${result.findings}');
    }
  }

  test('ayrılan deniz ürünleri ve hardal/kereviz birbirini etkilemez', () {
    table([
      ('karides', 'crustaceans', danger),
      ('karides', 'fish', safe),
      ('karides', 'molluscs', safe),
      ('somon', 'fish', danger),
      ('somon', 'crustaceans', safe),
      ('midye', 'molluscs', danger),
      ('midye', 'crustaceans', safe),
      ('mürekkep balığı', 'molluscs', danger),
      ('mürekkep balığı', 'fish', safe),
      ('istiridye mantarı', 'molluscs', safe),
      ('istiridye mantarı', 'mushroom', danger),
      ('hardal', 'mustard', danger),
      ('hardal', 'celery', safe),
      ('kereviz', 'celery', danger),
      ('kereviz', 'mustard', safe),
    ]);
  });

  test('yeni hassasiyetler: kesin, şüpheli ve karıştırılmayanlar', () {
    table([
      ('acı bakla unu', 'lupin', danger),
      ('bakla', 'lupin', safe),
      ('dana eti', 'pescatarian', danger),
      ('somon', 'pescatarian', safe),
      ('jelatin', 'pescatarian', caution),
      ('sodyum nitrit', 'nitrite', danger),
      ('koruyucu (E 250)', 'nitrite', danger),
      ('sucuk', 'nitrite', caution),
      ('palm yağı', 'palm_oil', danger),
      ('bitkisel yağ (palm, ayçiçek)', 'palm_oil', danger),
      ('bitkisel yağ', 'palm_oil', caution),
      ('bitkisel yağ (ayçiçek)', 'palm_oil', safe),
      ('ayçiçek yağı', 'palm_oil', safe),
      ('retinil palmitat', 'palm_oil', safe),
      ('mısır şurubu', 'corn_syrup', danger),
      ('glikoz-fruktoz şurubu', 'corn_syrup', danger),
      ('glikoz şurubu', 'corn_syrup', caution),
      ('mısır nişastası', 'corn_syrup', safe),
      ('kafein', 'caffeine', danger),
      ('kahve', 'caffeine', danger),
      ('kakao', 'caffeine', caution),
      ('kakao yağı', 'caffeine', safe),
      ('kafeinsiz kahve', 'caffeine', safe),
      ('papatya çayı', 'caffeine', safe),
      ('renklendirici (kahverengi)', 'caffeine', safe),
      ('kolajen', 'caffeine', safe),
      ('kakaolu bisküvi', 'cocoa', danger),
      ('çikolata', 'cocoa', danger),
      ('mantar', 'mushroom', danger),
      ('ekmek mayası', 'yeast', danger),
      ('maya özü', 'yeast', danger),
      ('peynir mayası', 'yeast', safe),
      ('mayonez', 'yeast', safe),
      ('mayasız ekmek', 'yeast', safe),
      ('levrek', 'vegan', danger),
      ('ıstakoz', 'vegetarian', danger),
    ]);
    expect(
      analyzer.analyze('İçindekiler: su, tuz. Palm yağı içermez.', {
        'palm_oil',
      }).status,
      safe,
    );
  });

  group('laktozsuz ürünler', () {
    const milk = 'milk';
    const lactose = 'lactose_intolerance';

    ResultStatus st(String text, String id, {bool fuzzy = true}) =>
        analyzer.analyze(text, {id}, fuzzy: fuzzy).status;

    test('laktozsuz süt laktozda bulgu değil, süt alerjisinde kırmızı', () {
      for (final text in [
        'İçindekiler: laktozsuz süt, şeker, tuz',
        'İçindekiler: laktozsuz yarım yağlı süt, şeker, tuz',
        'İçindekiler: süt (laktozsuz), şeker, tuz',
        'Ingredients: lactose free milk, sugar, salt',
      ]) {
        expect(st(text, lactose), safe, reason: text);
        expect(st(text, milk), danger, reason: text);
      }
    });

    test('yalnız yanındaki maddeyi kapsar', () {
      for (final text in [
        'İçindekiler: laktozsuz süt, krema, tuz',
        'İçindekiler: laktozsuz süt ve krema, tuz',
        'İçindekiler: laktozsuz süt, peynir altı suyu tozu, tuz',
        'İçindekiler: laktozsuz süt, laktoz, tuz',
      ]) {
        expect(st(text, lactose), danger, reason: text);
      }
    });

    test('ürünün bütünü laktozsuzsa sarı ve nedeni yazar', () {
      for (final text in [
        'İçindekiler: süt, laktaz enzimi, tuz',
        'İçindekiler: süt, şeker, tuz. Laktoz içermez.',
        'İçindekiler: süt, şeker, tuz. Laktozsuzdur.',
        'Ingredients: milk, sugar, salt. Lactose free.',
      ]) {
        final result = analyzer.analyze(text, {lactose}, fuzzy: true);
        expect(result.status, caution, reason: text);
        expect(
          reasonLines(result, dictionary).single,
          contains('laktozsuz olduğu'),
          reason: text,
        );
        expect(st(text, milk), danger, reason: text);
      }
    });

    test('laktozsuz ibaresi yoksa süt ürünü ve laktoz kırmızıdır', () {
      expect(st('İçindekiler: süt, şeker, tuz', lactose), danger);
      expect(st('İçindekiler: su, laktoz, tuz', lactose), danger);
      expect(st('İçindekiler: süt, laktoz, laktaz', lactose), danger);
    });

    test('barkodda süt etiketi laktozsuz sütü kırmızı yapmaz', () async {
      Future<ResultStatus> evaluate(String text, String id) async {
        final product = OffProduct.fromJson({
          'ingredients_text_tr': text,
          'allergens_tags': ['en:milk'],
        });
        final evaluator = ProductEvaluator(analyzer, _EchoTranslator());
        return (await evaluator.evaluate(product, {id}))!.result.status;
      }

      expect(await evaluate('laktozsuz süt, şeker, tuz', lactose), safe);
      expect(await evaluate('laktozsuz süt, şeker, tuz', milk), danger);
      expect(await evaluate('süt, laktaz enzimi, tuz', lactose), caution);
      expect(await evaluate('şeker, tuz, su', lactose), danger);
    });
  });

  group('kendi yasaklı maddeleri', () {
    Set<String> own(String text) => parseOwnItems(text).toSet();

    ResultStatus st(String text, String item) =>
        analyzer.analyze(text, own(item), fuzzy: true).status;

    test('yazılanı temizler, virgülden böler, kısa olanı almaz', () {
      expect(parseOwnItems('  Tarçın '), ['own:tarçın']);
      expect(parseOwnItems('tarçın, KİVİ ,, muz'), [
        'own:tarçın',
        'own:kivi',
        'own:muz',
      ]);
      expect(parseOwnItems('mısır   nişastası'), ['own:mısır nişastası']);
      expect(parseOwnItems('E 330'), ['own:e330']);
      expect(parseOwnItems('su'), isEmpty);
      expect(parseOwnItems('123'), isEmpty);
      expect(parseOwnItems('a' * 41), isEmpty);
      expect(ownItemName('own:tarçın'), 'Tarçın');
      expect(ownItemName('own:e330'), 'E330');
      expect(isOwnItem('gluten'), isFalse);
    });

    test('kesin geçerse kırmızı, içerebilir ise sarı, yoksa yeşil', () {
      expect(st('İçindekiler: şeker, tarçın, tuz', 'Tarçın'), danger);
      expect(st('İçindekiler: şeker, TARCIN, tuz', 'tarçın'), danger);
      expect(st('İçindekiler: şeker, tarçınlı un, tuz', 'tarçın'), danger);
      expect(
        st('İçindekiler: şeker, su, tuz. Tarçın içerebilir.', 'tarçın'),
        caution,
      );
      expect(st('İçindekiler: şeker, su, tuz', 'tarçın'), safe);
      expect(st('İçindekiler: şeker, asit (E 330), tuz', 'e330'), danger);
      expect(st('İçindekiler: şeker, mısır şurubu', 'mısır şurup'), danger);
      expect(st('İçindekiler: şeker, zencefil, tuz', 'zencefıl'), danger);
    });

    test('olumsuz ifade kırmızı yapmaz ve beyan olarak görünür', () {
      final result = analyzer.analyze(
        'İçindekiler: şeker, su, tuz. Tarçın içermez.',
        own('tarçın'),
      );
      expect(result.status, safe);
      expect(result.freeClaims, ['tarçın']);
      expect(st('İçindekiler: tarçınsız çay, şeker, tuz', 'tarçın'), safe);
    });

    test('kısa kelime başka kelimenin başını yakalamaz', () {
      for (final (text, item) in [
        ('balık', 'bal'),
        ('balsamik sirke', 'bal'),
        ('narenciye', 'nar'),
        ('çayır otu', 'çay'),
      ]) {
        expect(st('İçindekiler: şeker, $text, tuz', item), safe, reason: text);
      }
      for (final (text, item) in [
        ('ballı', 'bal'),
        ('nar suyu', 'nar'),
        ('yeşil çayı', 'çay'),
        ('muzlu', 'muz'),
        ('balı', 'bal'),
      ]) {
        expect(
          st('İçindekiler: şeker, $text, tuz', item),
          danger,
          reason: text,
        );
      }
    });

    test('sözlük hassasiyetleriyle birlikte çalışır, neden satırı yazar', () {
      final result = analyzer.analyze('İçindekiler: buğday unu, tarçın, tuz', {
        'gluten',
        'own:tarçın',
      });
      expect(reasonLines(result, dictionary), [
        'Buğday unu: gluten içerir.',
        'Tarçın: yasaklı listenizde.',
      ]);
    });

    test('etiket karelerini birleştirirken de aranır', () {
      final result = analyzeReadings(analyzer, [
        'İçindekiler: şeker, su',
        'İçindekiler: şeker, tarçın',
      ], own('tarçın'))!;
      expect(result.status, danger);
      expect(result.findings, [
        const Finding('own:tarçın', FindingKind.definite, 'tarçın'),
      ]);
    });

    test('çelişen "içermez" beyanı listelenmez', () {
      final result = analyzeReadings(analyzer, [
        'İçindekiler: şeker, tarçın, su. Tarçın içermez.',
      ], own('tarçın'))!;
      expect(result.status, danger);
      expect(result.freeClaims, isEmpty);
    });
  });

  group('eski kimlikler', () {
    test('birleşik seçim parçalarının hepsine çevrilir', () {
      expect(expandLegacyIds(['lactose', 'gluten']), {
        'milk',
        'lactose_intolerance',
        'gluten',
      });
      expect(expandLegacyIds(['fish_shellfish']), {
        'fish',
        'crustaceans',
        'molluscs',
      });
      expect(expandLegacyIds(['mustard_celery', 'own:kivi']), {
        'mustard',
        'celery',
        'own:kivi',
      });
    });

    test('eski tarama kaydındaki hassasiyetler de çevrilir', () {
      final data = ScanRecord(
        createdAt: DateTime(2026),
        source: ScanSource.label,
        status: safe,
        reasons: const [],
        checkedFor: const ['mustard_celery'],
      ).toMap();
      expect(ScanRecord.fromMap('a', data)!.checkedFor, ['mustard', 'celery']);
    });
  });

  test('28 hassasiyet, dört kategori, 14 alerjen, benzersiz kimlikler', () {
    expect(AppStrings.sensitivities, hasLength(28));
    expect({for (final s in AppStrings.sensitivities) s.id}, hasLength(28));
    expect(AppStrings.sensitivityGroups, hasLength(4));
    expect(AppStrings.sensitivityGroups.first.items, hasLength(14));
  });
}

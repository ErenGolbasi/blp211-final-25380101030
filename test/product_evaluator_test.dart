import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/dictionary.dart';
import 'package:okibi/models/off_product.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/services/analyzer.dart';
import 'package:okibi/services/product_evaluator.dart';
import 'package:okibi/services/result_text.dart';
import 'package:okibi/services/translator.dart';

// Sahte çevirmen: ML Kit çağırmaz, verilen metni döndürür ya da hata verir.
class FakeTranslator implements Translator {
  FakeTranslator({this.output = 'şeker, tuz, kakao', this.fails = false});

  final String output;
  final bool fails;

  /// Çevirmene gönderilen metinler.
  final List<String> calls = [];

  @override
  Future<bool> isReady() async => true;

  @override
  Future<String> toTurkish(String english) async {
    calls.add(english);
    if (fails) throw Exception('çeviri yok');
    return output;
  }
}

void main() {
  final dict = Dictionary.parse(
    File('assets/dictionary/tr.json').readAsStringSync(),
  );

  Future<ProductEvaluation?> evaluate(
    Map<String, dynamic> product,
    Set<String> ids, [
    FakeTranslator? translator,
  ]) => ProductEvaluator(
    Analyzer(dict),
    translator ?? FakeTranslator(),
  ).evaluate(OffProduct.fromJson(product), ids);

  const tag = AppStrings.offTagSource;

  test('Türkçe metin: buğday unu -> kırmızı, çeviri yok', () async {
    final translator = FakeTranslator();
    final e = (await evaluate(
      {'ingredients_text_tr': 'buğday unu, şeker, tuz'},
      {'gluten'},
      translator,
    ))!;
    expect(e.result.status, ResultStatus.danger);
    expect(e.usedTranslation, isFalse);
    expect(e.translationFailed, isFalse);
    expect(e.otherLanguageOnly, isFalse);
    expect(translator.calls, isEmpty);
  });

  test('İngilizce metin: milk powder -> kırmızı', () async {
    final translator = FakeTranslator();
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, whole milk powder'},
      {'lactose'},
      translator,
    ))!;
    expect(e.result.status, ResultStatus.danger);
    expect(translator.calls, ['sugar, whole milk powder']);
  });

  test('yalnız çevirinin bulduğu madde -> kırmızı', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, curd'},
      {'lactose'},
      FakeTranslator(output: 'şeker, peynir'),
    ))!;
    expect(e.result.status, ResultStatus.danger);
    expect(e.result.findings, [
      const Finding('lactose', FindingKind.definite, 'peynir'),
    ]);
    expect(e.usedTranslation, isTrue);
    expect(e.translationFailed, isFalse);
  });

  test('temiz İngilizce + temiz çeviri -> yeşil', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, salt, cocoa'},
      {'lactose'},
    ))!;
    expect(e.result.status, ResultStatus.safe);
    expect(e.result.findings, isEmpty);
    expect(e.result.unreadable, isFalse);
    expect(e.usedTranslation, isTrue);
  });

  test('çeviri hatası -> sarı', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, salt, cocoa'},
      {'lactose'},
      FakeTranslator(fails: true),
    ))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.translationFailed, isTrue);
    expect(e.usedTranslation, isFalse);
  });

  test('boş çeviri de hata sayılır -> sarı', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, salt, cocoa'},
      {'lactose'},
      FakeTranslator(output: '  '),
    ))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.translationFailed, isTrue);
    expect(e.usedTranslation, isFalse);
  });

  test('çeviri hatası kesin bulguyu silmez -> kırmızı', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, whole milk powder'},
      {'lactose'},
      FakeTranslator(fails: true),
    ))!;
    expect(e.result.status, ResultStatus.danger);
    expect(e.translationFailed, isTrue);
  });

  test('yalnız başka dil + etiket en:milk -> kırmızı', () async {
    final e = (await evaluate(
      {
        'lang': 'de',
        'ingredients_text': 'Zucker, Kakao',
        'allergens_tags': ['en:milk'],
      },
      {'lactose'},
    ))!;
    expect(e.result.status, ResultStatus.danger);
    expect(e.result.findings, [
      const Finding('lactose', FindingKind.definite, tag),
    ]);
    expect(e.otherLanguageOnly, isTrue);
  });

  test('yalnız başka dil, etiket yok -> sarı', () async {
    final translator = FakeTranslator();
    final e = (await evaluate(
      {'lang': 'de', 'ingredients_text': 'Zucker, Kakao'},
      {'lactose'},
      translator,
    ))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.result.unreadable, isFalse);
    expect(e.otherLanguageOnly, isTrue);
    expect(translator.calls, isEmpty);
  });

  test('temiz metin + traces en:nuts -> sarı (iz)', () async {
    final e = (await evaluate(
      {
        'ingredients_text_tr': 'şeker, tuz, kakao',
        'traces_tags': ['en:nuts'],
      },
      {'tree_nuts'},
    ))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.result.findings, [
      const Finding('tree_nuts', FindingKind.trace, tag),
    ]);
  });

  test('en:fish + vegan -> kırmızı', () async {
    final e = (await evaluate(
      {
        'ingredients_text_tr': 'şeker, tuz, kakao',
        'allergens_tags': ['en:fish'],
      },
      {'vegan'},
    ))!;
    expect(e.result.status, ResultStatus.danger);
  });

  test('ne metin ne etiket -> null', () async {
    expect(await evaluate({'product_name': 'Ürün'}, {'lactose'}), isNull);
  });

  test(
    "Open Food Facts'in alt çizgili yazımı: _süt_ tozu -> kırmızı",
    () async {
      final e = (await evaluate(
        {'ingredients_text_tr': '_süt_ tozu'},
        {'lactose'},
      ))!;
      expect(e.result.status, ResultStatus.danger);
    },
  );

  test('etiket eşlemesi tasarımdaki tabloyla aynı', () async {
    const table = {
      'en:gluten': {'gluten'},
      'en:milk': {'lactose', 'vegan'},
      'en:eggs': {'egg', 'vegan'},
      'en:peanuts': {'peanut'},
      'en:nuts': {'tree_nuts'},
      'en:soybeans': {'soy'},
      'en:sesame-seeds': {'sesame'},
      'en:fish': {'fish_shellfish', 'vegan', 'vegetarian'},
      'en:crustaceans': {'fish_shellfish', 'vegan', 'vegetarian'},
      'en:molluscs': {'fish_shellfish', 'vegan', 'vegetarian'},
      'en:mustard': {'mustard_celery'},
      'en:celery': {'mustard_celery'},
      'en:sulphur-dioxide-and-sulphites': {'sulfite'},
    };
    final allIds = {for (final s in AppStrings.sensitivities) s.id};
    for (final entry in table.entries) {
      final e = (await evaluate({
        'allergens_tags': [entry.key],
      }, allIds))!;
      expect(
        {for (final f in e.result.findings) f.sensitivityId},
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('seçilmemiş hassasiyetin etiketi bulgu olmaz', () async {
    final e = (await evaluate(
      {
        'ingredients_text_tr': 'şeker, tuz, kakao',
        'allergens_tags': ['en:milk', 'en:lupin'],
        'traces_tags': ['en:nuts'],
      },
      {'gluten'},
    ))!;
    expect(e.result.status, ResultStatus.safe);
    expect(e.result.findings, isEmpty);
  });

  test('yalnız etiket var, eşleşme yok -> yeşil değil', () async {
    final e = (await evaluate(
      {
        'allergens_tags': ['en:milk'],
      },
      {'gluten'},
    ))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.result.unreadable, isFalse);
  });

  test('bulgular ve beyanlar sırayla, tekrarsız birleşir', () async {
    final e = (await evaluate(
      {
        'ingredients_text_tr': 'süt, şeker. Domuz içermez.',
        'ingredients_text_en': 'milk, sugar. Contains no pork.',
        'allergens_tags': ['en:milk', 'en:milk'],
      },
      {'lactose'},
      FakeTranslator(output: 'süt, peynir, şeker. Domuz içermez.'),
    ))!;
    expect(e.result.findings, [
      const Finding('lactose', FindingKind.definite, 'süt'),
      const Finding('lactose', FindingKind.definite, 'milk (süt)'),
      const Finding('lactose', FindingKind.definite, 'peynir'),
      const Finding('lactose', FindingKind.definite, tag),
    ]);
    expect(e.result.freeClaims, ['domuz']);
  });

  test('bütün metinler çok kısa -> okunamadı, sarı', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar'},
      {'lactose'},
      FakeTranslator(output: 'şeker'),
    ))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.result.unreadable, isTrue);
    expect(e.result.noSensitivitiesSelected, isFalse);
  });

  test('metinlerden biri okunuyorsa okunamadı denmez', () async {
    final e = (await evaluate(
      {
        'ingredients_text_tr': 'şeker',
        'ingredients_text_en': 'sugar, salt, cocoa',
      },
      {'lactose'},
    ))!;
    expect(e.result.unreadable, isFalse);
    expect(e.result.status, ResultStatus.safe);
  });

  test('hassasiyet seçilmemişse bildirilir', () async {
    final e = (await evaluate({
      'ingredients_text_tr': 'şeker, tuz, kakao',
    }, {}))!;
    expect(e.result.noSensitivitiesSelected, isTrue);
  });

  test('kesin etiket bulgusu varsa aynı maddenin iz etiketi düşer', () async {
    final e = (await evaluate(
      {
        'allergens_tags': ['en:gluten'],
        'traces_tags': ['en:gluten', 'en:nuts'],
      },
      {'gluten', 'tree_nuts'},
    ))!;
    expect(e.result.findings, [
      const Finding('gluten', FindingKind.definite, tag),
      const Finding('tree_nuts', FindingKind.trace, tag),
    ]);
  });

  test('etiket bulgusunun neden satırı', () async {
    final e = (await evaluate(
      {
        'allergens_tags': ['en:milk'],
        'traces_tags': ['en:nuts'],
      },
      {'lactose', 'tree_nuts'},
    ))!;
    expect(reasonLines(e.result, dict), [
      'Open Food Facts alerjen bilgisi: süt/laktoz kaynağıdır.',
      'Open Food Facts alerjen bilgisi: eser miktarda bulunabilir '
          '(Ağaç kuruyemişleri).',
    ]);
  });

  test('Türkçe "n/a" -> yeşil değil', () async {
    final e = (await evaluate({'ingredients_text_tr': 'n/a'}, {'lactose'}))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.result.unreadable, isTrue);
  });

  test('İngilizce "n/a" -> yeşil değil', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'n/a'},
      {'lactose'},
      FakeTranslator(output: 'n/a'),
    ))!;
    expect(e.result.status, ResultStatus.caution);
  });

  test('okunamayan çeviri hata sayılır -> sarı', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, salt, cocoa'},
      {'lactose'},
      FakeTranslator(output: '.'),
    ))!;
    expect(e.result.status, ResultStatus.caution);
    expect(e.translationFailed, isTrue);
    expect(e.usedTranslation, isFalse);
  });

  // Yeşil için gerçek bir içindekiler listesi olduğuna dair kanıt gerekir.
  group('doğrulanamayan metin yeşil olmaz', () {
    const german = 'Zucker, Weizenmehl, Vollmilchpulver';
    final cases = <String, (Map<String, dynamic>, FakeTranslator)>{
      'lang tr ama Almanca': (
        {'lang': 'tr', 'ingredients_text': german},
        FakeTranslator(),
      ),
      'lang en ama Almanca': (
        {'lang': 'en', 'ingredients_text': german},
        FakeTranslator(output: german),
      ),
      'bilgi bulunmamaktadır': (
        {'ingredients_text_tr': 'bilgi bulunmamaktadır'},
        FakeTranslator(),
      ),
      'not available': (
        {'ingredients_text_tr': 'not available'},
        FakeTranslator(),
      ),
      '"süß" içindeki "su" sayılmaz': (
        {'ingredients_text_tr': 'süß, Zucker, Kakao'},
        FakeTranslator(),
      ),
    };
    for (final entry in cases.entries) {
      test('${entry.key} -> sarı', () async {
        final (product, translator) = entry.value;
        final e = (await evaluate(product, {'gluten', 'lactose'}, translator))!;
        expect(e.result.status, ResultStatus.caution);
      });
    }

    test('Türkçe gerçek liste yeşil kalır', () async {
      final e = (await evaluate(
        {'ingredients_text_tr': 'şeker, kakao yağı, tuz'},
        {'gluten', 'lactose'},
      ))!;
      expect(e.result.status, ResultStatus.safe);
    });

    test('İngilizce gerçek liste + temiz çeviri yeşil kalır', () async {
      final e = (await evaluate(
        {'ingredients_text_en': 'sugar, cocoa butter, salt'},
        {'gluten', 'lactose'},
        FakeTranslator(output: 'şeker, kakao yağı, tuz'),
      ))!;
      expect(e.result.status, ResultStatus.safe);
    });
  });

  group('tanınmayan alerjen etiketi', () {
    for (final field in ['allergens_tags', 'traces_tags']) {
      test('$field içinde tr:süt -> sarı', () async {
        final e = (await evaluate(
          {
            'ingredients_text_tr': 'şeker, tuz, kakao',
            field: ['tr:süt'],
          },
          {'lactose'},
        ))!;
        expect(e.result.status, ResultStatus.caution);
      });
    }

    test('en:lupin ve en:none bilinen sayılır -> yeşil', () async {
      final e = (await evaluate(
        {
          'ingredients_text_tr': 'şeker, tuz, kakao',
          'allergens_tags': ['en:lupin', 'en:none'],
          'traces_tags': ['en:none'],
        },
        {'lactose'},
      ))!;
      expect(e.result.status, ResultStatus.safe);
    });
  });

  group('"içermez" beyanı yalnız etiketin kendi metninden', () {
    test('çeviriden gelen beyan listelenmez', () async {
      final e = (await evaluate(
        {'ingredients_text_en': 'sugar, salt, cocoa'},
        {'lactose'},
        FakeTranslator(output: 'şeker, kakao. Süt içermez.'),
      ))!;
      expect(e.result.freeClaims, isEmpty);
    });

    test('bulguyla çelişen beyan düşer', () async {
      final e = (await evaluate(
        {
          'ingredients_text_en': 'sugar, salt, cocoa. Does not contain milk.',
          'allergens_tags': ['en:milk'],
        },
        {'lactose'},
      ))!;
      expect(e.result.status, ResultStatus.danger);
      expect(e.result.freeClaims, isNot(contains('süt')));
    });

    test('iz bulgusuyla çelişen beyan da düşer, diğeri kalır', () async {
      final e = (await evaluate(
        {
          'ingredients_text_tr': 'şeker, tuz, kakao. Süt içermez. '
              'Koruyucu içermez.',
          'traces_tags': ['en:milk'],
        },
        {'lactose'},
      ))!;
      expect(e.result.freeClaims, ['koruyucu']);
    });
  });

  test('okunamayan çeviri bulgu eklediyse çeviri notu gösterilir', () async {
    final e = (await evaluate(
      {'ingredients_text_en': 'sugar, salt, cocoa'},
      {'lactose'},
      FakeTranslator(output: 'peynir'),
    ))!;
    expect(e.result.status, ResultStatus.danger);
    expect(e.translationFailed, isTrue);
    expect(e.usedTranslation, isTrue);
  });
}

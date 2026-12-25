// Open Food Facts istemcisinin testleri: sahte HTTP istemcisi, ağ yok.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:okibi/services/off_client.dart';

const barcode = '8690504158912';

/// Gövdeyi gerçek sunucu gibi UTF-8 bayt olarak döndürür.
http.Response utf8Response(Object json, [int statusCode = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(json)), statusCode);

/// Verilen ürünü "bulundu" diye döndüren istemci.
OffClient clientFor(Map<String, dynamic> product) => OffClient(
      client: MockClient(
        (request) async => utf8Response({'status': 1, 'product': product}),
      ),
    );

void main() {
  group('ürün alanları', () {
    test('Türkçe karakterler doğru çözülür, etiketler okunur', () async {
      final product = await clientFor({
        'product_name': 'Çikolatalı Gofret',
        'lang': 'tr',
        'ingredients_text': 'buğday unu, şeker, süt tozu, yağ',
        'allergens_tags': ['en:gluten', 'en:milk'],
        'traces_tags': ['en:nuts'],
      }).fetch(barcode);

      expect(product!.name, 'Çikolatalı Gofret');
      expect(product.turkishText, 'buğday unu, şeker, süt tozu, yağ');
      expect(product.englishText, isNull);
      expect(product.hasOtherLanguageOnly, isFalse);
      expect(product.allergenTags, ['en:gluten', 'en:milk']);
      expect(product.traceTags, ['en:nuts']);
    });

    test('dile özel alanlar genel metinden önce gelir', () async {
      final product = await clientFor({
        'lang': 'tr',
        'ingredients_text': 'genel metin',
        'ingredients_text_tr': 'şeker',
        'ingredients_text_en': 'sugar',
      }).fetch(barcode);

      expect(product!.turkishText, 'şeker');
      expect(product.englishText, 'sugar');
    });

    test('lang en ise genel metin İngilizce sayılır', () async {
      final product = await clientFor({
        'lang': 'en',
        'ingredients_text': 'wheat flour, sugar',
      }).fetch(barcode);

      expect(product!.englishText, 'wheat flour, sugar');
      expect(product.turkishText, isNull);
      expect(product.hasOtherLanguageOnly, isFalse);
    });

    test('yalnız başka dilde metin varsa işaretlenir', () async {
      final product = await clientFor({
        'lang': 'de',
        'ingredients_text': 'Weizenmehl, Zucker',
      }).fetch(barcode);

      expect(product!.turkishText, isNull);
      expect(product.englishText, isNull);
      expect(product.hasOtherLanguageOnly, isTrue);
    });

    test('boş metin null, eksik etiket boş liste olur', () async {
      final product = await clientFor({
        'product_name': '  ',
        'lang': 'tr',
        'ingredients_text': '',
        'ingredients_text_tr': ' \n ',
        'ingredients_text_en': '',
      }).fetch(barcode);

      expect(product!.name, isNull);
      expect(product.turkishText, isNull);
      expect(product.englishText, isNull);
      expect(product.hasOtherLanguageOnly, isFalse);
      expect(product.allergenTags, isEmpty);
      expect(product.traceTags, isEmpty);
    });
  });

  group('ürün adı', () {
    Future<String?> nameOf(Map<String, dynamic> product) async =>
        (await clientFor(product).fetch(barcode))!.name;

    test('Bulgarca kayıtta Türkçe ad gösterilir (Eti Karam)', () async {
      // Gerçek kayıt: 8690526095417
      expect(
        await nameOf({
          'lang': 'bg',
          'product_name': 'Ети Карам',
          'product_name_tr': 'Eti Karam Gurme Bitter Çikolatalı Gofret 50 G',
          'product_name_en': 'Eti Karam Gourmet Dark-Chocolate Wafer 50 g',
        }),
        'Eti Karam Gurme Bitter Çikolatalı Gofret 50 G',
      );
    });

    test('Türkçe ad yoksa İngilizce ad gösterilir', () async {
      expect(
        await nameOf({
          'lang': 'bg',
          'product_name': 'Pop kek лимон',
          'product_name_tr': ' ',
          'product_name_en': 'pop kek eti',
        }),
        'pop kek eti',
      );
    });

    test('Türkçe kaydın genel adı İngilizce addan önce gelir', () async {
      expect(
        await nameOf({
          'lang': 'tr',
          'product_name': 'Burçak',
          'product_name_en': 'Biscuit',
        }),
        'Burçak',
      );
    });

    test('Latin harfli başka dil adı kalır', () async {
      expect(
        await nameOf({'lang': 'fr', 'product_name': 'Crème brûlée %54'}),
        'Crème brûlée %54',
      );
    });

    test('HTML işaretleri ve fazla boşluklar temizlenir', () async {
      // Gerçek kayıtlar: 8690526076379, 8690632765365
      expect(
        await nameOf({'product_name': 'Browni &quot;Intense&quot; &amp; Kek'}),
        'Browni "Intense" & Kek',
      );
      expect(
        await nameOf({'product_name': ' neskafe 3  1\n arada  gold '}),
        'neskafe 3 1 arada gold',
      );
    });

    test('iki parçalı harf birleştirilir', () async {
      expect(await nameOf({'product_name': 'Bi\u0307skrem Fi\u0307ndi\u0307k'}),
          'Biskrem Findik');
    });

    test('tek harf ya da yalnız rakam ad sayılmaz', () async {
      for (final name in ['a', '8690632762883', '-']) {
        expect(await nameOf({'product_name': name}), isNull, reason: name);
      }
    });

    test('okunabilir ad yoksa null olur, uygulama adı sorar', () async {
      for (final name in ['КЕКС ЕТИ', 'Попкейк Mini', 'شوكولاتة', '巧克力']) {
        expect(
          await nameOf({
            'lang': 'en',
            'product_name': name,
            'product_name_en': name,
          }),
          isNull,
          reason: name,
        );
      }
    });
  });

  group('sonuç alınamayan durumlar', () {
    Future<Object?> fetchWith(MockClientHandler handler) =>
        OffClient(client: MockClient(handler)).fetch(barcode);

    test('status 0: ürün yok', () async {
      expect(await fetchWith((_) async => utf8Response({'status': 0})), isNull);
    });

    test('HTTP 503', () async {
      final result = await fetchWith(
        (_) async => utf8Response({'status': 1, 'product': {}}, 503),
      );
      expect(result, isNull);
    });

    test('internet yok: ayrı hata (bulunamadı ile karışmaz)', () async {
      await expectLater(
        fetchWith((_) async => throw http.ClientException('bağlantı yok')),
        throwsA(isA<OffOfflineException>()),
      );
    });

    test('bozuk JSON', () async {
      expect(await fetchWith((_) async => http.Response('abc', 200)), isNull);
    });

    test('beklenmeyen JSON yapısı', () async {
      expect(await fetchWith((_) async => utf8Response([1, 2])), isNull);
      expect(await fetchWith((_) async => utf8Response({'status': 1})), isNull);
    });

    // testWidgets sahte saat kullanır; 8 saniye gerçekten beklenmez.
    testWidgets('8 saniyede yanıt gelmezse bağlantı hatası', (tester) async {
      final never = Completer<http.Response>();
      var finished = false;
      Object? result = 'henüz yok';
      fetchWith((_) => never.future).then<void>(
        (value) {},
        onError: (Object error) {
          finished = true;
          result = error;
        },
      );

      await tester.pump(const Duration(seconds: 7));
      expect(finished, isFalse);
      await tester.pump(const Duration(seconds: 2));
      expect(finished, isTrue);
      expect(result, isA<OffOfflineException>());
    });
  });

  group('istek', () {
    test('geçersiz barkodda istek yapılmaz', () async {
      var calls = 0;
      final client = OffClient(
        client: MockClient((_) async {
          calls++;
          return utf8Response({'status': 0});
        }),
      );

      for (final bad in ['abc', '123', '', '123456789012345', '1234567a']) {
        expect(await client.fetch(bad), isNull);
      }
      expect(calls, 0);
    });

    test('adres, alanlar ve User-Agent', () async {
      late http.Request sent;
      final client = OffClient(
        client: MockClient((request) async {
          sent = request;
          return utf8Response({'status': 0});
        }),
      );

      await client.fetch(barcode);

      expect(sent.method, 'GET');
      expect(sent.url.scheme, 'https');
      expect(sent.url.host, 'world.openfoodfacts.org');
      expect(sent.url.path, '/api/v2/product/$barcode.json');
      expect(
        sent.url.queryParameters['fields'],
        'product_name,product_name_tr,product_name_en,lang,'
        'ingredients_text,ingredients_text_tr,'
        'ingredients_text_en,allergens_tags,traces_tags',
      );
      // OFF_CONTACT verilmeden derlenince iletişim bilgisi eklenmez.
      expect(sent.headers['User-Agent'], 'Okibi/1.0');
      expect(OffClient.userAgent, 'Okibi/1.0');
    });
  });

  test('hata türü debug çıktısına yazılır', () async {
    final lines = <String?>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => lines.add(message);
    addTearDown(() => debugPrint = original);

    final client = OffClient(
      client: MockClient((request) async => throw http.ClientException('yok')),
    );
    await expectLater(
      client.fetch(barcode),
      throwsA(isA<OffOfflineException>()),
    );
    debugPrint = original;

    expect(lines.single, contains('ClientException'));
  });
}

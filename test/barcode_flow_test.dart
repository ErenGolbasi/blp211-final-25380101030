// Barkod akışı: sahte barkod okuyucu, sahte HTTP istemcisi ve sahte çevirmen.
// Testler ağ, kamera ve ML Kit kullanmaz.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/barcode_screen.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/product_lookup_screen.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/barcode_reader.dart';
import 'package:okibi/services/dictionary_loader.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/label_reader.dart';
import 'package:okibi/services/off_client.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/translator.dart';
import 'package:okibi/services/wallet_store.dart';

import 'helpers.dart';

class FakeBarcodeReader implements BarcodeReader {
  FakeBarcodeReader({this.code = '8690504158912', this.error});

  final String? code;
  final Object? error;

  @override
  Future<String?> scan(BuildContext context) async {
    if (error != null) throw error!;
    return code;
  }
}

class FakeTranslator implements Translator {
  FakeTranslator({
    this.output = 'şeker, tuz, kakao',
    this.ready = true,
    this.fails = false,
    this.gate,
  });

  final String output;
  final bool ready;
  final bool fails;

  /// Verilirse çeviri bu tamamlanana kadar bekler.
  final Completer<String>? gate;

  /// Dil paketi kaç kez soruldu?
  int isReadyCalls = 0;

  @override
  Future<bool> isReady() async {
    isReadyCalls++;
    return ready;
  }

  @override
  Future<String> toTurkish(String english) async {
    if (fails) throw Exception('çeviri yok');
    if (gate != null) return gate!.future;
    return output;
  }
}

// "Etiketi çek" düğmesi için: fotoğraf çekmeden vazgeçen okuyucu.
class FakeLabelReader implements LabelReader {
  int takeCount = 0;

  @override
  Future<LabelPhoto?> takePhoto(BuildContext context) async {
    takeCount++;
    return null;
  }

  @override
  Future<List<String>> readTexts(LabelPhoto photo) async => [];
}

class BrokenProfileStore extends InMemoryProfileStore {
  @override
  Future<Set<String>> load(String userId) async => throw Exception('veritabanı');
}

class BrokenHistoryStore extends InMemoryHistoryStore {
  @override
  Future<String> add(String userId, ScanRecord record) async =>
      throw Exception('veritabanı');
}

// Giriş yapan kullanıcının geçmişi.
Future<List<ScanRecord>> history() =>
    HistoryStore.instance.list(AuthService.instance.currentUser!.id);

http.Response jsonResponse(Map<String, dynamic> body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

// Open Food Facts'in "ürün bulundu" yanıtı veren sahte istemci.
OffClient offWith(Map<String, dynamic> product) => OffClient(
  client: MockClient(
    (request) async => jsonResponse({'status': 1, 'product': product}),
  ),
);

const turkishProduct = {
  'product_name': 'Deneme Bisküvi',
  'ingredients_text_tr': 'buğday unu, şeker, tuz',
};

const englishProduct = {
  'product_name': 'Deneme Kakao',
  'ingredients_text_en': 'sugar, salt, cocoa',
};

void main() {
  setUp(() async {
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('ayse');
    await ProfileStore.instance.save(AuthService.instance.currentUser!.id, {
      'gluten',
    });
    BarcodeReader.instance = FakeBarcodeReader();
    OffClient.instance = offWith(turkishProduct);
    Translator.instance = FakeTranslator();
  });

  Future<void> openShell(WidgetTester tester) async {
    // Sözlük gerçek zamanda bir kez yüklenir; sonra bellekten gelir.
    await tester.runAsync(DictionaryLoader.load);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const MainShell()),
    );
  }

  Future<void> scan(WidgetTester tester) async {
    await openShell(tester);
    await tester.tap(find.text(AppStrings.scanBarcode));
    await tester.pumpAndSettle();
  }

  // Bekleme ekranında sürekli dönen gösterge olduğu için pumpAndSettle olmaz.
  Future<void> startScan(WidgetTester tester) async {
    await openShell(tester);
    await tester.tap(find.text(AppStrings.scanBarcode));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  void expectHomeReady(WidgetTester tester) {
    expect(find.byType(ResultScreen), findsNothing);
    for (final label in [AppStrings.scanLabel, AppStrings.scanBarcode]) {
      final button = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(button.onPressed, isNotNull, reason: label);
    }
  }

  testWidgets('barkod → Sonuç: ürün adı, kırmızı, neden, kaynak (K4)', (
    tester,
  ) async {
    Uri? requested;
    OffClient.instance = OffClient(
      client: MockClient((request) async {
        requested = request.url;
        return jsonResponse({'status': 1, 'product': turkishProduct});
      }),
    );
    await scan(tester);

    expect(requested!.path, contains('8690504158912'));
    expect(find.text('Deneme Bisküvi'), findsOneWidget);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
    expect(find.text(AppStrings.offSource), findsOneWidget);
    expect(find.text(AppStrings.offVolunteers), findsOneWidget);
    expect(find.text(AppStrings.translationNote), findsNothing);

    // Geri dönünce Ana sayfa açılır ve düğmeler açıktır.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expectHomeReady(tester);
  });

  testWidgets('barkod sonucu geçmişe ürün adıyla kaydedilir', (tester) async {
    await scan(tester);

    final record = (await history()).single;
    expect(record.source, ScanSource.barcode);
    expect(record.productName, 'Deneme Bisküvi');
    expect(record.status, ResultStatus.danger);
    expect(record.foundFor, ['gluten']); // İstatistik bunu sayar
    expect(record.speech, contains('found.gluten')); // Sesli okuma
    expect(record.reasons, ['Buğday unu: gluten içerir.']);
    expect(record.footnotes, [AppStrings.offSource, AppStrings.offVolunteers]);
  });

  testWidgets('barkod 10 coin kazandırır, aynı gün ikincisi kazandırmaz', (
    tester,
  ) async {
    final id = AuthService.instance.currentUser!.id;
    Future<int> coins() async =>
        (await WalletStore.instance.loadWallet(id)).coins;
    WalletStore.instance = InMemoryWalletStore();
    await scan(tester);
    expect(find.text(AppStrings.coinsEarned(10)), findsOneWidget);
    expect(await coins(), 10);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.scanBarcode));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text(AppStrings.coinsEarned(10)), findsNothing);
    expect(await coins(), 10);
  });

  testWidgets('coin eklenemezse sonuç yine gösterilir', (tester) async {
    WalletStore.instance = InMemoryWalletStore()..fail = true;
    await scan(tester);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.text(AppStrings.coinsEarned(10)), findsNothing);
  });

  testWidgets('adı olan barkod ürününde ad sorulmaz', (tester) async {
    await scan(tester);
    expect(find.text(AppStrings.productNameTitle), findsNothing);
  });

  testWidgets('adı olmayan barkod ürününde ad sorulur', (tester) async {
    OffClient.instance = offWith({'ingredients_text_tr': 'buğday unu, şeker'});
    await scan(tester);

    expect(find.text(AppStrings.productNameTitle), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Ev bisküvisi');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text('Ev bisküvisi'), findsOneWidget);
    expect((await history()).single.productName, 'Ev bisküvisi');
  });

  testWidgets('kaydetme hata verse de Sonuç açılır', (tester) async {
    HistoryStore.instance = BrokenHistoryStore();
    await scan(tester);

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
  });

  testWidgets('İngilizce ürün: çeviri atfı gösterilir', (tester) async {
    OffClient.instance = offWith(englishProduct);
    await scan(tester);

    expect(find.text(AppStrings.resultSafe), findsOneWidget);
    await scrollToText(tester, AppStrings.translationNote);
    expect(find.text(AppStrings.translationNote), findsOneWidget);
  });

  testWidgets('ürün kayıtlı değil: pencere, Kapat → Ana sayfa (K5)', (
    tester,
  ) async {
    OffClient.instance = OffClient(
      client: MockClient((request) async => jsonResponse({'status': 0})),
    );
    await scan(tester);

    expect(find.text(AppStrings.productNotFound), findsOneWidget);
    expect(await history(), isEmpty);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.productNotFound), findsNothing);
    expectHomeReady(tester);
  });

  testWidgets('internet yok: aynı pencere, uygulama kapanmaz (K5)', (
    tester,
  ) async {
    OffClient.instance = OffClient(
      client: MockClient(
        (request) async => throw http.ClientException('internet yok'),
      ),
    );
    await scan(tester);

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.productNotFound), findsOneWidget);
    expect(await history(), isEmpty);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expectHomeReady(tester);
  });

  testWidgets('internet yok: ne yapılacağı söylenir', (tester) async {
    OffClient.instance = OffClient(
      client: MockClient(
        (request) async => throw http.ClientException('internet yok'),
      ),
    );
    await scan(tester);

    expect(find.text(AppStrings.offlineTitle), findsOneWidget);
    expect(find.text(AppStrings.offlineHint), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    expect(find.text(AppStrings.retry), findsOneWidget);
    expect(find.text(AppStrings.scanTheLabel), findsOneWidget);
  });

  testWidgets('Tekrar dene aynı barkodu yeniden sorar', (tester) async {
    var calls = 0;
    OffClient.instance = OffClient(
      client: MockClient((request) async {
        calls++;
        if (calls == 1) throw http.ClientException('internet yok');
        return jsonResponse({'status': 0});
      }),
    );
    await scan(tester);

    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text(AppStrings.offlineTitle), findsNothing);
    expect(find.text(AppStrings.productNotFound), findsOneWidget);
  });

  testWidgets('pencerede Etiketi çek etiket akışını başlatır', (tester) async {
    final labelReader = FakeLabelReader();
    LabelReader.instance = labelReader;
    OffClient.instance = offWith({'product_name': 'Boş ürün'});
    await scan(tester);

    // Ne metin ne alerjen etiketi: ürün bulunamadı sayılır.
    expect(find.text(AppStrings.productNotFound), findsOneWidget);
    await tester.tap(find.text(AppStrings.scanTheLabel));
    await tester.pumpAndSettle();
    expect(labelReader.takeCount, 1);
    expectHomeReady(tester);
  });

  testWidgets('barkod okumadan vazgeçilirse hiçbir şey olmaz', (tester) async {
    BarcodeReader.instance = FakeBarcodeReader(code: null);
    await scan(tester);

    expect(find.byType(ProductLookupScreen), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expectHomeReady(tester);
  });

  testWidgets('okuyucu hatası: mesaj, düğmeler açık', (tester) async {
    BarcodeReader.instance = FakeBarcodeReader(error: Exception('kamera'));
    await scan(tester);

    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
    expectHomeReady(tester);
  });

  testWidgets('arama sırasında hata: mesaj, düğmeler açık', (tester) async {
    ProfileStore.instance = BrokenProfileStore();
    await scan(tester);

    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
    expectHomeReady(tester);
  });

  testWidgets('arama sürerken geri dönülürse istisna ve Sonuç yok', (
    tester,
  ) async {
    final gate = Completer<http.Response>();
    OffClient.instance = OffClient(
      client: MockClient((request) => gate.future),
    );
    await startScan(tester);
    expect(find.text(AppStrings.searchingProduct), findsOneWidget);

    // Geri dönüş animasyonu sürerken yanıt gelir.
    await tester.binding.handlePopRoute();
    await tester.pump();
    gate.complete(jsonResponse({'status': 1, 'product': turkishProduct}));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ProductLookupScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expectHomeReady(tester);
  });

  testWidgets('çeviri hatası: sarı ve uyarı satırı', (tester) async {
    OffClient.instance = offWith(englishProduct);
    Translator.instance = FakeTranslator(fails: true);
    await scan(tester);

    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(find.text(AppStrings.translationFailedLine), findsOneWidget);
    expect(find.textContaining(AppStrings.noRiskFound), findsNothing);
    expect(find.text(AppStrings.translationNote), findsNothing);
  });

  testWidgets('dil paketi mesajı; 60 sn sonra çeviri hatası sayılır', (
    tester,
  ) async {
    OffClient.instance = offWith(englishProduct);
    Translator.instance = FakeTranslator(
      ready: false,
      gate: Completer<String>(), // hiç tamamlanmaz
    );
    await startScan(tester);
    expect(find.text(AppStrings.downloadingTranslator), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(find.text(AppStrings.translationFailedLine), findsOneWidget);
  });

  testWidgets('Türkçe üründe dil paketi mesajı çıkmaz', (tester) async {
    final translator = FakeTranslator(ready: false);
    Translator.instance = translator;
    await scan(tester);
    // İngilizce metin yoksa dil paketi hiç sorulmaz, mesaj da yazılmaz.
    expect(translator.isReadyCalls, 0);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
  });

  testWidgets('yalnız başka dilde metin: sarı ve nedeni', (tester) async {
    OffClient.instance = offWith({
      'lang': 'de',
      'ingredients_text': 'Zucker, Kakao',
    });
    await scan(tester);

    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(find.text(AppStrings.otherLanguageLine), findsOneWidget);
    expect(find.textContaining(AppStrings.noRiskFound), findsNothing);
  });

  testWidgets('yalnız alerjen etiketi, eşleşme yok: sarı ve nedeni', (
    tester,
  ) async {
    OffClient.instance = offWith({
      'allergens_tags': ['en:milk'],
    });
    await scan(tester);

    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(find.text(AppStrings.noIngredientsTextLine), findsOneWidget);
    expect(find.textContaining(AppStrings.noRiskFound), findsNothing);
  });

  test('yalnız 8-14 rakamlı ilk değer barkod sayılır', () {
    expect(
      firstProductBarcode([null, 'abc', '123', '8690504158912']),
      '8690504158912',
    );
    expect(firstProductBarcode(['12345678', '8690504158912']), '12345678');
    expect(firstProductBarcode(['123456789012345', 'https://x']), isNull);
    expect(firstProductBarcode([]), isNull);
  });

  testWidgets('kamera izni reddedilirse uyarı yazısı çıkar', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const method = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/method',
    );
    // state 2: reddedildi; request: yine verilmedi.
    messenger.setMockMethodCallHandler(method, (call) async {
      if (call.method == 'state') return 2;
      if (call.method == 'request') return false;
      return null;
    });
    final events = [
      const EventChannel('dev.steenbakker.mobile_scanner/scanner/event'),
      const EventChannel(
        'dev.steenbakker.mobile_scanner/scanner/deviceOrientation',
      ),
    ];
    for (final channel in events) {
      messenger.setMockStreamHandler(
        channel,
        MockStreamHandler.inline(onListen: (arguments, sink) {}),
      );
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(method, null);
      for (final channel in events) {
        messenger.setMockStreamHandler(channel, null);
      }
    });

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const BarcodeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.cameraPermissionNeeded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('doğrulanamayan metin: sarı ve nedeni', (tester) async {
    OffClient.instance = offWith({
      'ingredients_text_tr': 'bilgi bulunmamaktadır',
    });
    await scan(tester);

    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(
      find.text('İçindekiler metni doğrulanamadı; etiketi fotoğraflayın.'),
      findsOneWidget,
    );
    expect(find.textContaining(AppStrings.noRiskFound), findsNothing);
  });

  testWidgets('tanınmayan alerjen etiketi: sarı ve nedeni', (tester) async {
    OffClient.instance = offWith({
      'ingredients_text_tr': 'şeker, tuz, kakao',
      'allergens_tags': ['en:glicuse'],
    });
    await scan(tester);

    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(
      find.text(
        "Open Food Facts'te tanınmayan bir alerjen bilgisi var; "
        'ambalajı kontrol edin.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining(AppStrings.noRiskFound), findsNothing);
  });

  test('çeviri hatası satırı tekrar denemeyi söyler', () {
    expect(
      AppStrings.translationFailedLine,
      'Çeviri yapılamadı; İngilizce metin tam doğrulanamadı. '
      'Birazdan tekrar deneyin.',
    );
  });
}

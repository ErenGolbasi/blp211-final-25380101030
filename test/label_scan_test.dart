// Etiket tarama akışı: sahte okuyucuyla kamera ve OCR kullanılmaz.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/label_scan_screen.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/dictionary_loader.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/label_reader.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/wallet_store.dart';

import 'helpers.dart';

class FakeLabelReader implements LabelReader {
  FakeLabelReader({
    this.path = 'x.jpg',
    this.paths,
    this.texts,
    this.text = '',
    this.takeError,
    this.otherReadings = const [],
    this.readError,
    this.gate,
  });

  final String? path;
  // Verilirse çekim sırasına göre yol / metin döner (Tekrar çek testi).
  final List<String?>? paths;
  final List<String>? texts;
  final String text;
  final Object? takeError;
  // Aynı fotoğrafın ek okumaları (seri çekim / düzleştirilmiş).
  final List<String> otherReadings;
  final Object? readError;
  final Completer<String>? gate;

  int takeCount = 0;
  int readCount = 0;

  @override
  Future<LabelPhoto?> takePhoto(BuildContext context) async {
    takeCount++;
    if (takeError != null) throw takeError!;
    final taken = paths != null ? paths![takeCount - 1] : path;
    return taken == null ? null : LabelPhoto([taken]);
  }

  @override
  Future<List<String>> readTexts(LabelPhoto photo) async {
    if (readError != null) throw readError!;
    if (gate != null) return [await gate!.future];
    readCount++;
    return [texts != null ? texts![readCount - 1] : text, ...otherReadings];
  }
}

// Kaydetme hep hata verir.
class BrokenHistoryStore extends InMemoryHistoryStore {
  @override
  Future<String> add(String userId, ScanRecord record) async =>
      throw Exception('veritabanı');
}

// Kaydetme, gate tamamlanana kadar bekler.
class SlowHistoryStore extends InMemoryHistoryStore {
  final Completer<void> gate = Completer<void>();

  @override
  Future<String> add(String userId, ScanRecord record) async {
    await gate.future;
    return super.add(userId, record);
  }
}

// Giriş yapan kullanıcının geçmişi.
Future<List<ScanRecord>> history() =>
    HistoryStore.instance.list(AuthService.instance.currentUser!.id);

void main() {
  setUp(() async {
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('ayse');
    await ProfileStore.instance.save(AuthService.instance.currentUser!.id, {
      'gluten',
    });
  });

  // Kabuğu açar, Etiket tara'ya dokunur; sözlük yüklemesi için runAsync.
  Future<void> scan(
    WidgetTester tester,
    LabelReader reader, {
    bool settle = true,
  }) async {
    LabelReader.instance = reader;
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const MainShell()),
    );
    await tester.runAsync(() async {
      await tester.tap(find.text(AppStrings.scanLabel));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    if (settle) {
      await tester.pumpAndSettle();
      // Sayfa kapanınca Ana sayfa pencere açar; gerçek zaman tanıyıp bekle.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  testWidgets('buğday unu kırmızı sonuç verir (K3)', (tester) async {
    await scan(
      tester,
      FakeLabelReader(text: 'İçindekiler: buğday unu, şeker, tuz.'),
    );
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
  });

  testWidgets('etiket 10 coin kazandırır, okunamayan kazandırmaz', (
    tester,
  ) async {
    final id = AuthService.instance.currentUser!.id;
    Future<int> coins() async =>
        (await WalletStore.instance.loadWallet(id)).coins;
    WalletStore.instance = InMemoryWalletStore();
    await scan(tester, FakeLabelReader(text: 'İçindekiler: su'));
    expect(await coins(), 0);
    await tester.pumpWidget(const SizedBox());
    await scan(
      tester,
      FakeLabelReader(text: 'İçindekiler: buğday unu, şeker, tuz.'),
    );
    expect(await coins(), 10);
  });

  testWidgets('sonuç geçmişe bir kez kaydedilir', (tester) async {
    await scan(
      tester,
      FakeLabelReader(
        text: 'İçindekiler: buğday unu, şeker, tuz. Koruyucu içermez.',
      ),
    );

    final record = (await history()).single;
    expect(record.source, ScanSource.label);
    expect(record.status, ResultStatus.danger);
    expect(record.reasons, ['Buğday unu: gluten içerir.']);
    expect(record.foundFor, ['gluten']); // İstatistik bunu sayar
    expect(record.speech, ['status.danger', 'found.gluten']); // Sesli okuma
    expect(record.claims, ['koruyucu']);
    expect(record.productName, isNull);
    expect(record.footnotes, isEmpty);
  });

  Future<void> answer(
    WidgetTester tester,
    String button, [
    String? name,
  ]) async {
    if (name != null) await tester.enterText(find.byType(TextField), name);
    await tester.tap(find.text(button));
    await tester.pumpAndSettle();
  }

  testWidgets('etiket sonucunda ürün adı sorulur ve geçmişe yazılır', (
    tester,
  ) async {
    await scan(tester, FakeLabelReader(text: 'İçindekiler: buğday unu, şeker'));

    expect(find.text(AppStrings.productNameTitle), findsOneWidget);
    await answer(tester, AppStrings.save, '  Kakaolu bisküvi ');

    expect(find.text(AppStrings.productNameTitle), findsNothing);
    expect(find.text('Kakaolu bisküvi'), findsOneWidget);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect((await history()).single.productName, 'Kakaolu bisküvi');
  });

  testWidgets('Atla ya da boş ad: kayıt adsız kalır', (tester) async {
    await scan(tester, FakeLabelReader(text: 'İçindekiler: buğday unu, şeker'));
    await answer(tester, AppStrings.skip, 'yazıldı ama atlandı');
    expect((await history()).single.productName, isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await scan(tester, FakeLabelReader(text: 'İçindekiler: buğday unu, şeker'));
    await answer(tester, AppStrings.save, '   ');
    expect(find.text(AppStrings.productNameTitle), findsNothing);
    expect((await history()).first.productName, isNull);
  });

  testWidgets('kaydetme hata verse de Sonuç açılır', (tester) async {
    HistoryStore.instance = BrokenHistoryStore();
    await scan(tester, FakeLabelReader(text: 'İçindekiler: buğday unu, şeker'));

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    // Kayıt yoksa ad da sorulmaz.
    expect(find.text(AppStrings.productNameTitle), findsNothing);
  });

  testWidgets('kayıt sürerken geri dönülürse Sonuç açılmaz', (tester) async {
    final store = SlowHistoryStore();
    HistoryStore.instance = store;
    await tester.runAsync(DictionaryLoader.load);
    await scan(
      tester,
      FakeLabelReader(text: 'İçindekiler: buğday unu, şeker'),
      settle: false,
    );

    await tester.binding.handlePopRoute();
    await tester.pump();
    store.gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ResultScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('vazgeçilirse hiçbir şey açılmaz', (tester) async {
    await scan(tester, FakeLabelReader(path: null));
    expect(find.byType(LabelScanScreen), findsNothing);
    expect(find.byType(ResultScreen), findsNothing);
    expect(find.text(AppStrings.scanLabel), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('İçindekiler başlığı yoksa bulunamadı penceresi çıkar', (
    tester,
  ) async {
    await scan(tester, FakeLabelReader(text: 'Marka X kurabiye 250 g'));
    expect(find.text(AppStrings.noIngredientsTitle), findsOneWidget);
    expect(find.text(AppStrings.noIngredientsBody), findsOneWidget);
    expect(find.byType(ResultScreen), findsNothing);
    expect(await history(), isEmpty);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noIngredientsTitle), findsNothing);
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(AppStrings.scanLabel),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('Tekrar çek yeniden fotoğraf çektirir', (tester) async {
    final reader = FakeLabelReader(
      paths: ['a.jpg', 'b.jpg'],
      texts: ['Marka X kurabiye 250 g', 'İçindekiler: buğday unu, şeker'],
    );
    await scan(tester, reader);
    expect(find.text(AppStrings.noIngredientsTitle), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text(AppStrings.retake));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(reader.takeCount, 2);
    expect(find.text(AppStrings.resultDanger), findsOneWidget);
  });

  testWidgets('boş metin de bulunamadı penceresi verir', (tester) async {
    await scan(tester, FakeLabelReader(text: ''));
    expect(find.text(AppStrings.noIngredientsTitle), findsOneWidget);
    expect(find.byType(ResultScreen), findsNothing);
  });

  testWidgets('yalnızca başlık varsa sarı ve okunamadı verir', (tester) async {
    await scan(tester, FakeLabelReader(text: 'İçindekiler:'));
    expect(find.text(AppStrings.resultCaution), findsOneWidget);
    expect(find.textContaining(AppStrings.unreadableText), findsOneWidget);
  });

  void expectErrorOnHome(WidgetTester tester) {
    expect(find.byType(ResultScreen), findsNothing);
    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(AppStrings.scanLabel),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(button.onPressed, isNotNull);
  }

  testWidgets('readText hatası Ana sayfada hata gösterir', (tester) async {
    await scan(
      tester,
      FakeLabelReader(readError: Exception('ocr')),
      settle: false,
    );
    // Gerçek zaman tanı, sonra animasyonu ilerlet (SnackBar 4 sn görünür).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expectErrorOnHome(tester);
  });

  testWidgets('takePhoto hatası Ana sayfada hata gösterir', (tester) async {
    await scan(tester, FakeLabelReader(takeError: Exception('kamera')));
    expectErrorOnHome(tester);
  });

  testWidgets('okuma sürerken geri dönülürse istisna olmaz', (tester) async {
    final gate = Completer<String>();
    await scan(tester, FakeLabelReader(gate: gate), settle: false);
    expect(find.byType(LabelScanScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      gate.complete('buğday unu');
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ResultScreen), findsNothing);
  });

  // Geri dönüş animasyonu sürerken (ekran hâlâ ağaçtayken) okuma biterse
  // alttaki Ana sayfa değiştirilmemeli ve kapatılmamalı.
  final lateEnds = <String, void Function(Completer<String>)>{
    'sonuç': (gate) => gate.complete('İçindekiler: buğday unu, şeker'),
    'başlık yok': (gate) => gate.complete('Marka X kurabiye'),
    'hata': (gate) => gate.completeError(Exception('ocr')),
  };
  for (final entry in lateEnds.entries) {
    testWidgets('geri dönüş sürerken okuma biterse (${entry.key})', (
      tester,
    ) async {
      await tester.runAsync(DictionaryLoader.load);
      final gate = Completer<String>();
      await scan(tester, FakeLabelReader(gate: gate), settle: false);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.runAsync(() async {
        entry.value(gate);
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ResultScreen), findsNothing);
      expect(find.byType(LabelScanScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
    });
  }

  testWidgets('başlık yalnız ikinci okumada: yine sonuç açılır', (
    tester,
  ) async {
    await scan(
      tester,
      FakeLabelReader(
        text: 'Marka adı 1 L',
        otherReadings: ['İçindekiler: buğday unu, şeker, tuz.'],
      ),
    );

    expect(find.text(AppStrings.resultDanger), findsOneWidget);
    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
  });
}

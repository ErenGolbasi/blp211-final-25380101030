// Ana kabuk, sekmeler, Barkod ve Sonuç sayfalarının gezinme testleri.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/screens/login_screen.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/product_lookup_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/barcode_reader.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/dictionary_loader.dart';
import 'package:okibi/services/label_reader.dart';
import 'package:okibi/services/off_client.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/widgets/scan_button.dart';

import 'helpers.dart';

// Kamera yerine sabit barkod döndüren sahte okuyucu.
class _FakeBarcodeReader implements BarcodeReader {
  @override
  Future<String?> scan(BuildContext context) async => '8690504158912';
}

// Kamera ve OCR yerine sabit metin döndüren sahte okuyucu.
class _FakeReader implements LabelReader {
  @override
  Future<LabelPhoto?> takePhoto(BuildContext context) async =>
      const LabelPhoto(['x.jpg']);

  @override
  Future<List<String>> readTexts(LabelPhoto photo) async => [
    'İçindekiler: buğday unu, şeker',
  ];
}

void main() {
  setUp(() async {
    // Bellekte çalışan servis; test1 kaydolur ve giriş yapar.
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('test1');
  });

  Future<void> openShell(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const MainShell()),
    );
  }

  // Alt çubuktaki bir sekmeye dokunur.
  Future<void> goTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sekmeler arası geçiş ve Profil durumu korunur', (tester) async {
    await openShell(tester);
    expect(find.text('Merhaba, test1'), findsOneWidget);

    await goTab(tester, AppStrings.tabProfile);
    await tapSensitivity(tester, 'Gluten');
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).first)
          .value,
      isTrue,
    );

    await goTab(tester, AppStrings.tabHistory);
    await goTab(tester, AppStrings.tabProfile);
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).first)
          .value,
      isTrue,
    );
  });

  testWidgets('büyük düğme barkod okutur, altındaki uzun düğme etiket tarar', (
    tester,
  ) async {
    await openShell(tester);
    final big = find.byType(ScanButton);
    Finder inBig(Finder what) => find.descendant(of: big, matching: what);
    expect(inBig(find.text(AppStrings.scanBarcode)), findsOneWidget);
    expect(inBig(find.byIcon(Icons.qr_code_scanner)), findsOneWidget);
    expect(inBig(find.text(AppStrings.scanLabel)), findsNothing);
    expect(
      tester.getTopLeft(find.text(AppStrings.scanLabel)).dy,
      greaterThan(tester.getBottomLeft(big).dy),
    );
  });

  testWidgets('Etiket tara Sonuç açar', (tester) async {
    LabelReader.instance = _FakeReader();
    await ProfileStore.instance.save(AuthService.instance.currentUser!.id, {
      'gluten',
    });
    await openShell(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text(AppStrings.scanLabel));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();

    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
    expect(find.text('Ambalajı kendiniz de kontrol edin'), findsOneWidget);
  });

  testWidgets('Barkod okut → Sonuç → geri → Ana sayfa', (tester) async {
    BarcodeReader.instance = _FakeBarcodeReader();
    OffClient.instance = OffClient(
      client: MockClient(
        (request) async => http.Response.bytes(
          utf8.encode(
            '{"status": 1, "product": '
            '{"ingredients_text_tr": "buğday unu, şeker"}}',
          ),
          200,
        ),
      ),
    );
    await ProfileStore.instance.save(AuthService.instance.currentUser!.id, {
      'gluten',
    });
    await tester.runAsync(DictionaryLoader.load);
    await openShell(tester);
    await tester.tap(find.text(AppStrings.scanBarcode));
    await tester.pumpAndSettle();

    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
    // Ürünün adı yok: ad penceresi açılır, atlanır.
    await tester.tap(find.text(AppStrings.skip));
    await tester.pumpAndSettle();

    // Geri dönünce Barkod sayfaları kapanmış, Ana sayfa görünmeli.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ProductLookupScreen), findsNothing);
    expect(find.text(AppStrings.scanLabel), findsOneWidget);
  });

  testWidgets('Geçmiş satırı Sonuç açar', (tester) async {
    await HistoryStore.instance.add(
      AuthService.instance.currentUser!.id,
      ScanRecord(
        createdAt: DateTime(2026, 12, 23, 14, 10),
        source: ScanSource.label,
        status: ResultStatus.danger,
        reasons: const ['Buğday unu: gluten içerir.'],
      ),
    );
    await openShell(tester);
    await goTab(tester, AppStrings.tabHistory);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(find.text('Buğday unu: gluten içerir.'), findsOneWidget);
  });

  testWidgets('Profil Kaydet bildirimi', (tester) async {
    await openShell(tester);
    await goTab(tester, AppStrings.tabProfile);
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(find.text(AppStrings.saved), findsOneWidget);
  });

  testWidgets('çıkış yığını temizler', (tester) async {
    await openShell(tester);
    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(AuthService.instance.currentUser, isNull);
    expect(
      Navigator.of(tester.element(find.byType(LoginScreen))).canPop(),
      isFalse,
    );
  });
}

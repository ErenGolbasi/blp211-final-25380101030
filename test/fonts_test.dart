// Yazı tipleri (SPEC 1.23): dosyalar, kilit, uygulama ve taşma denetimi.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_fonts.dart';
import 'package:okibi/app_looks.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/main.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/models/shop_item.dart';
import 'package:okibi/models/wallet.dart';
import 'package:okibi/screens/market_tab.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/theme_settings.dart';
import 'package:okibi/services/wallet_store.dart';
import 'package:okibi/widgets/font_scale.dart';

import 'helpers.dart';

/// Yazı tipi dosyasındaki harfler (cmap tablosu, biçim 4).
Set<int> _lettersIn(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final result = <int>{};
  // Dosyanın başında tabloların adı ve yeri yazar.
  for (var i = 0; i < data.getUint16(4); i++) {
    final entry = 12 + 16 * i;
    if (String.fromCharCodes(bytes, entry, entry + 4) != 'cmap') continue;
    final cmap = data.getUint32(entry + 8);
    for (var j = 0; j < data.getUint16(cmap + 2); j++) {
      final table = cmap + data.getUint32(cmap + 4 + 8 * j + 4);
      if (data.getUint16(table) != 4) continue;
      final size = data.getUint16(table + 6); // bölüm sayısının iki katı
      for (var k = 0; k < size; k += 2) {
        final end = data.getUint16(table + 14 + k);
        final startAt = table + 16 + size + k;
        final start = data.getUint16(startAt);
        final delta = data.getUint16(startAt + size);
        final offsetAt = startAt + 2 * size;
        final offset = data.getUint16(offsetAt);
        for (var code = start; code <= end && code != 0xFFFF; code++) {
          final glyph = offset == 0
              ? (code + delta) & 0xFFFF
              : data.getUint16(offsetAt + offset + 2 * (code - start));
          if (glyph != 0) result.add(code); // 0: harf yok
        }
      }
    }
  }
  return result;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late InMemoryWalletStore store;
  String userId() => AuthService.instance.currentUser!.id;
  final caveat = AppFont.byName('caveat');
  final atkinson = AppFont.byName('atkinson');

  void reset() {
    ThemeSettings.light.value = false;
    ThemeSettings.look.value = okibi;
    ThemeSettings.font.value = phoneFont;
  }

  setUp(() async {
    ThemeStore.instance = InMemoryThemeStore();
    reset();
    WalletStore.instance = store = InMemoryWalletStore();
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('test1');
  });
  tearDown(reset);

  test('her yazı tipinin adı, dosyası ve lisansı var', () async {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final font in appFonts) {
      expect(AppStrings.fontNames, contains(font.name));
      expect(AppStrings.fontAbouts, contains(font.name));
      expect(font.item.id, matches(RegExp(r'^font:[a-z_]+$')));
      expect(font.item.price, ShopKind.font.price);
      if (font.family == null) continue;
      expect(pubspec, matches(RegExp('- family: ${font.family}\\s')));
      expect(File('assets/fonts/${font.name}.ttf').existsSync(), isTrue);
      expect(
        await rootBundle.loadString('assets/fonts/${font.name}-OFL.txt'),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
    expect(appFonts.where((font) => font.free), [phoneFont, atkinson]);
    expect(AppFont.byName('silinmis'), phoneFont);
  });

  // Eksik harf başka yazı tipinden tamamlanır, göze çarpmaz; bu yüzden
  // dosyanın kendi harf listesi okunur.
  test('her yazı tipi dosyasında bütün Türkçe harfler var', () {
    const needed =
        'abcçdefgğhıijklmnoöprsştuüvyzABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ'
        'xqwXQWâ0123456789.,:;!?%()/+-–…•"\'';
    final files = Directory('assets/fonts')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.ttf'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final letters = _lettersIn(file.readAsBytesSync());
      expect(
        needed.runes.where((rune) => !letters.contains(rune)),
        isEmpty,
        reason: file.path,
      );
    }
  });

  test('lisanslar "Lisanslar" sayfasına eklenir', () async {
    registerFontLicenses();
    final packages = <String>{
      await for (final entry in LicenseRegistry.licenses) ...entry.packages,
    };
    expect(packages, containsAll(['Atkinson', 'Courier', 'Lora', 'Caveat']));
  });

  Future<void> openFonts(WidgetTester tester, Wallet wallet) async {
    // Bütün liste görünsün diye uzun ekran.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    store.wallets[userId()] = wallet;
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.tabProfile));
    await tester.pumpAndSettle();
    final row = find.widgetWithText(ListTile, AppStrings.fontsTitle);
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  testWidgets('ücretsiz yazı tipi hemen uygulanır ve hatırlanır', (
    tester,
  ) async {
    await openFonts(tester, const Wallet());
    await tester.tap(find.text('Atkinson'));
    await tester.pumpAndSettle();
    expect(ThemeSettings.font.value, atkinson);
    expect(await ThemeStore.instance.loadFont(), 'atkinson');
    final theme = Theme.of(tester.element(find.text(AppStrings.licenses)));
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Atkinson');
    // Düğmeler aileyi kendiliğinden almaz; ayrıca denetlenir.
    for (final style in [
      theme.filledButtonTheme.style,
      theme.outlinedButtonTheme.style,
    ]) {
      expect(style!.textStyle!.resolve({})!.fontFamily, 'Atkinson');
    }
  });

  testWidgets('kilitli yazı tipi uygulanmaz, Market sekmesine götürür', (
    tester,
  ) async {
    await openFonts(tester, const Wallet(coins: 500));
    expect(find.byIcon(Icons.lock), findsNWidgets(6));
    await tester.tap(find.text('Daktilo'));
    await tester.pumpAndSettle();
    expect(ThemeSettings.font.value, phoneFont);
    await tester.tap(find.text(AppStrings.seeInMarket));
    await tester.pumpAndSettle();
    expect(find.byType(MarketTab).hitTestable(), findsOneWidget);
  });

  testWidgets('marketten 100 coine alınır ve kullanılır', (tester) async {
    store.wallets[userId()] = const Wallet(coins: 150);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.tabMarket));
    await tester.pumpAndSettle();
    final price = find.widgetWithText(FilledButton, AppStrings.coinPrice(100));
    await tester.scrollUntilVisible(
      price,
      200,
      scrollable: find
          .descendant(
            of: find.byType(MarketTab),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(price.first);
    await tester.pumpAndSettle();
    await tester.tap(price.first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.buy));
    await tester.pumpAndSettle();
    expect(store.wallets[userId()]!.coins, 50);
    expect(store.wallets[userId()]!.owned, {'font:grandstander'});
  });

  testWidgets('yazı tipini almamış hesap girince ücretsiz olana dönülür', (
    tester,
  ) async {
    await ThemeSettings.useFont(caveat);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(ThemeSettings.font.value, phoneFont);
  });

  testWidgets('küçük çizilen yazı tipi büyütülür, telefon ayarı korunur', (
    tester,
  ) async {
    ThemeSettings.font.value = caveat;
    late TextScaler scaler;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
        child: FontScale(
          child: Builder(
            builder: (context) {
              scaler = MediaQuery.textScalerOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(scaler.scale(10), closeTo(10 * 1.2 * caveat.scale, .001));
  });

  group('gerçek harflerle hiçbir ekran taşmaz', () {
    for (final font in appFonts.where((font) => font.family != null)) {
      testWidgets(font.name, (tester) async {
        final file = File('assets/fonts/${font.name}.ttf').readAsBytesSync();
        await tester.runAsync(
          () => (FontLoader(
            font.family!,
          )..addFont(Future.value(ByteData.sublistView(file)))).load(),
        );
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        store.wallets[userId()] = Wallet(
          coins: 12340,
          owned: {font.item.id},
        );
        await ProfileStore.instance.save(userId(), {'gluten', 'milk'});
        await HistoryStore.instance.add(
          userId(),
          ScanRecord(
            createdAt: DateTime(2026, 12, 25),
            source: ScanSource.barcode,
            productName: 'Çikolatalı fındıklı gofret',
            status: ResultStatus.danger,
            reasons: const ['Buğday unu: gluten içerir.'],
            checkedFor: const ['gluten', 'milk'],
            foundFor: const ['gluten'],
          ),
        );
        ThemeSettings.font.value = font;
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        for (final tab in [
          AppStrings.tabHistory,
          AppStrings.tabMarket,
          AppStrings.tabStats,
          AppStrings.tabProfile,
          AppStrings.tabHome,
        ]) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(tab),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: tab);
          // Sekme adı iki satıra bölünmez.
          final label = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(tab),
            ),
          );
          expect(
            label.getMaxIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(label.size.width + .5),
            reason: '$tab sekmesi',
          );
          final title = find.descendant(
            of: find.byType(AppBar),
            matching: find.text(tab),
          );
          expect(
            tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
            isFalse,
            reason: '$tab başlığı kesilmez',
          );
        }
        await tester.ensureVisible(find.text('Çikolatalı fındıklı gofret'));
        await tester.tap(find.text('Çikolatalı fındıklı gofret'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(AppStrings.share));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}

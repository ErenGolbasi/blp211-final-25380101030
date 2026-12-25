// Coin kazanma, Market sekmesi ve Temalar ekranı (SPEC 1.22).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_looks.dart';
import 'package:okibi/app_shape.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/main.dart';
import 'package:okibi/models/analysis.dart';
import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/shop_item.dart';
import 'package:okibi/models/wallet.dart';
import 'package:okibi/screens/market_tab.dart';
import 'package:okibi/screens/result_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/theme_settings.dart';
import 'package:okibi/services/wallet_store.dart';
import 'package:okibi/widgets/coins.dart';

import 'helpers.dart';

void main() {
  late InMemoryWalletStore store;
  String userId() => AuthService.instance.currentUser!.id;
  final ocean = AppLook.byName('okyanus');

  setUp(() async {
    ThemeStore.instance = InMemoryThemeStore();
    ThemeSettings.light.value = false;
    ThemeSettings.look.value = okibi;
    WalletStore.instance = store = InMemoryWalletStore();
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('test1');
  });
  tearDown(() {
    ThemeSettings.light.value = false;
    ThemeSettings.look.value = okibi;
  });

  Future<void> open(WidgetTester tester, {int coins = 0, String? tab}) async {
    store.wallets[userId()] = Wallet(coins: coins);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    if (tab == null) return;
    await tester.tap(
      find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)),
    );
    await tester.pumpAndSettle();
  }

  // Fiyat düğmesi: ilk sıradaki Okyanus.
  Finder price() => find
      .widgetWithText(FilledButton, AppStrings.coinPrice(200))
      .hitTestable()
      .first;

  test('bütün temaların adı, tanıtımı ve kuralların tanıdığı kimliği var', () {
    expect(appLooks.where((look) => look.free), [okibi]);
    for (final look in appLooks) {
      expect(AppStrings.lookNames, contains(look.name));
      expect(AppStrings.lookAbouts, contains(look.name));
      expect(look.item.id, matches(RegExp(r'^theme:[a-z_]+$')));
      expect(look.item.price, ShopKind.theme.price);
    }
    expect(appLooks.map((look) => look.name).toSet(), hasLength(5));
    // Her tema biçimde de farklıdır.
    expect(appLooks.map((look) => look.shape.scan).toSet(), hasLength(5));
    expect(appLooks.map((look) => look.shape.motif).toSet(), hasLength(5));
    expect(AppLook.byName('silinmis'), okibi);
  });

  testWidgets('ana sayfadaki coin sayısı Market sekmesini açar', (
    tester,
  ) async {
    await open(tester, coins: 40);
    expect(
      find.descendant(of: find.byType(CoinBadge), matching: find.text('40')),
      findsOneWidget,
    );
    await tester.tap(find.byType(CoinBadge));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.coinsToday(0, 10)), findsOneWidget);
  });

  testWidgets('coin yetmezse alınmaz, eksik sayı yazar', (tester) async {
    await open(tester, coins: 150, tab: AppStrings.tabMarket);
    await tester.tap(price());
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.coinsMissing(50)), findsOneWidget);
    expect(find.widgetWithText(FilledButton, AppStrings.buy), findsNothing);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(store.wallets[userId()]!.coins, 150);
  });

  testWidgets('vazgeçilirse coin harcanmaz', (tester) async {
    await open(tester, coins: 250, tab: AppStrings.tabMarket);
    await tester.tap(price());
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.buyBody(200, 50)), findsOneWidget);
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(store.wallets[userId()]!.coins, 250);
  });

  testWidgets('alınan tema kullanılır: renk ve biçim değişir', (tester) async {
    await open(tester, coins: 250, tab: AppStrings.tabMarket);
    await tester.tap(price());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.buy));
    await tester.pumpAndSettle();
    expect(store.wallets[userId()]!.coins, 50);
    expect(store.wallets[userId()]!.owned, {'theme:okyanus'});
    // Kendiliğinden değişmez, kullanıcı seçer.
    expect(ThemeSettings.look.value, okibi);

    await tester.tap(find.widgetWithText(OutlinedButton, AppStrings.use));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(MarketTab));
    expect(context.colors, ocean.night);
    expect(context.shape, AppShape.ocean);
    expect(find.text(AppStrings.inUse), findsOneWidget);
    expect(await ThemeStore.instance.loadLook(), 'okyanus');
  });

  group('Temalar', () {
    Future<void> openLooks(WidgetTester tester) async {
      await scrollToText(tester, AppStrings.looksTitle);
      await tester.tap(find.text(AppStrings.looksTitle));
      await tester.pumpAndSettle();
    }

    testWidgets('kilitli tema uygulanmaz, Market sekmesine götürür', (
      tester,
    ) async {
      await open(tester, coins: 500, tab: AppStrings.tabProfile);
      await openLooks(tester);
      expect(find.byIcon(Icons.lock), findsNWidgets(4));
      await tester.tap(find.text('Okyanus'));
      await tester.pumpAndSettle();
      expect(ThemeSettings.look.value, okibi);
      expect(find.text(AppStrings.lockedTitle('Okyanus')), findsOneWidget);
      await tester.tap(find.text(AppStrings.seeInMarket));
      await tester.pumpAndSettle();
      expect(find.byType(MarketTab).hitTestable(), findsOneWidget);
    });

    testWidgets('alınmış tema kilitsizdir ve dokununca uygulanır', (
      tester,
    ) async {
      await open(tester, tab: AppStrings.tabProfile);
      store.wallets[userId()] = Wallet(owned: {ocean.item.id});
      await openLooks(tester);
      expect(find.byIcon(Icons.lock), findsNWidgets(3));
      await tester.tap(find.text('Okyanus'));
      await tester.pumpAndSettle();
      expect(ThemeSettings.look.value, ocean);
      await tester.tap(find.text('Okibi moru'));
      await tester.pumpAndSettle();
      expect(ThemeSettings.look.value, okibi);
    });
  });

  testWidgets('temayı almamış hesap girince Okibi moruna dönülür', (
    tester,
  ) async {
    await ThemeSettings.use(ocean);
    await open(tester);
    expect(ThemeSettings.look.value, okibi);
  });

  testWidgets('cüzdan okunamazsa seçili tema kalır, uygulama açılır', (
    tester,
  ) async {
    await ThemeSettings.use(ocean);
    store.fail = true;
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(ThemeSettings.look.value, ocean);
    expect(find.text(AppStrings.scanBarcode), findsOneWidget);
  });

  testWidgets('sonuçta kazanılan coin yazar; kazanılmadıysa yazmaz', (
    tester,
  ) async {
    Widget screen(int coins) => MaterialApp(
      theme: AppTheme.night(),
      home: ResultScreen(
        key: ValueKey(coins),
        result: const AnalysisResult(
          status: ResultStatus.safe,
          findings: [],
          unreadable: false,
          noSensitivitiesSelected: false,
        ),
        reasons: const [],
        earnedCoins: coins,
      ),
    );
    await tester.pumpWidget(screen(10));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.coinsEarned(10)), findsOneWidget);
    await tester.pumpWidget(screen(0));
    await tester.pumpAndSettle();
    expect(find.byType(CoinsEarned), findsNothing);
  });
}

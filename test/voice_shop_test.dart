// Market sesleri (SPEC 1.25): kilit, dinleme, satın alma ve hesap değişimi.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/main.dart';
import 'package:okibi/models/wallet.dart';
import 'package:okibi/screens/market_tab.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/speech_player.dart';
import 'package:okibi/services/speech_settings.dart';
import 'package:okibi/services/voice_catalog.dart';
import 'package:okibi/services/wallet_store.dart';
import 'package:okibi/widgets/voice_avatar.dart';

import 'fake_speech.dart';
import 'helpers.dart';

void main() {
  late InMemoryWalletStore store;
  late FakeSpeechPlayer player;
  String userId() => AuthService.instance.currentUser!.id;
  Future<String?> chosen() async =>
      (await SpeechSettingsStore.instance.load()).voiceId;

  setUp(() async {
    WalletStore.instance = store = InMemoryWalletStore();
    SpeechPlayer.instance = player = FakeSpeechPlayer();
    SpeechSettingsStore.instance = InMemorySpeechSettingsStore();
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    AuthService.instance = newAuthService();
    await signIn('test1');
  });

  Future<void> open(WidgetTester tester, Wallet wallet, String tab) async {
    // Bütün liste görünsün diye uzun ekran.
    tester.view.physicalSize = const Size(800, 4600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    store.wallets[userId()] = wallet;
    await tester.runAsync(VoiceCatalog.load);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)),
    );
    await tester.pumpAndSettle();
  }

  // Market'te bir sesin portresi.
  Finder portrait(String id) => find.byWidgetPredicate(
    (widget) => widget is VoiceAvatar && widget.voice.id == id,
  );

  Finder button(String text) => find.descendant(
    of: find.byType(MarketTab),
    matching: find.ancestor(
      of: find.text(text),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    ),
  );

  testWidgets('Market altı kilitli sesi satar, ücretsizleri satmaz', (
    tester,
  ) async {
    await open(tester, const Wallet(), AppStrings.tabMarket);
    expect(find.byType(VoiceAvatar), findsNWidgets(6));
    for (final id in ['tr_robot', 'tr_peri', 'en_peri', 'de_robot']) {
      expect(portrait(id), findsOneWidget);
    }
    expect(portrait('tr_ada'), findsNothing);
    expect(button(AppStrings.coinPrice(300)), findsNWidgets(6));
  });

  testWidgets('satın almadan dinlenir; sekme değişince susar', (tester) async {
    await open(tester, const Wallet(), AppStrings.tabMarket);
    await tester.tap(portrait('en_robot'));
    await tester.pump();
    expect(player.played.single, ['assets/voices/en_robot/sample.m4a']);
    expect(tester.widget<VoiceAvatar>(portrait('en_robot')).talking, isTrue);
    expect(await chosen(), isNull); // dinlemek seçmek değildir

    await tester.tap(find.text(AppStrings.tabHome));
    await tester.pumpAndSettle();
    expect(player.stops, 1);
  });

  testWidgets('alınan ses kullanılır, öteki dildeki kilitli kalır', (
    tester,
  ) async {
    await open(tester, const Wallet(coins: 350), AppStrings.tabMarket);
    await tester.tap(button(AppStrings.coinPrice(300)).first);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.buyTitle('Robot (Türkçe)')), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.buy));
    await tester.pumpAndSettle();
    expect(store.wallets[userId()]!.coins, 50);
    expect(store.wallets[userId()]!.owned, {'voice:tr_robot'});
    expect(await chosen(), isNull);

    await tester.tap(button(AppStrings.use));
    await tester.pumpAndSettle();
    expect(await chosen(), 'tr_robot');
    expect(find.text(AppStrings.inUse), findsOneWidget);
    expect(button(AppStrings.coinPrice(300)), findsNWidgets(5));
  });

  group('Sesli okuma ekranı', () {
    Future<void> openSpeech(WidgetTester tester, Wallet wallet) async {
      await open(tester, wallet, AppStrings.tabProfile);
      await tester.tap(find.text(AppStrings.speechTitle));
      await tester.pumpAndSettle();
    }

    testWidgets('kilitli ses seçilmez, Market sekmesine götürür', (
      tester,
    ) async {
      await openSpeech(tester, const Wallet(coins: 900));
      expect(find.byIcon(Icons.lock), findsNWidgets(6));
      await tester.tap(portrait('tr_peri'));
      await tester.pumpAndSettle();
      expect(await chosen(), isNull);
      expect(player.played, isEmpty);
      expect(
        find.text(AppStrings.lockedTitle('Peri (Türkçe)')),
        findsOneWidget,
      );
      await tester.tap(find.text(AppStrings.seeInMarket));
      await tester.pumpAndSettle();
      expect(find.byType(MarketTab).hitTestable(), findsOneWidget);
    });

    testWidgets('alınan ses kilitsizdir; ücretsizler hep açıktır', (
      tester,
    ) async {
      await openSpeech(tester, const Wallet(owned: {'voice:tr_peri'}));
      expect(find.byIcon(Icons.lock), findsNWidgets(5));
      await tester.tap(portrait('tr_peri'));
      await tester.pump();
      expect(await chosen(), 'tr_peri');
      player.finish();
      await tester.pumpAndSettle();
      for (final id in ['tr_kaan', 'en_emma', 'de_jonas']) {
        await tester.tap(portrait(id));
        await tester.pump();
        expect(await chosen(), id);
        player.finish();
        await tester.pumpAndSettle();
      }
    });
  });

  testWidgets('sesi almamış hesap girince Ada\'ya dönülür', (tester) async {
    await SpeechSettingsStore.instance.save(
      const SpeechSettings(voiceId: 'de_robot', autoRead: true),
    );
    await open(tester, const Wallet(), AppStrings.tabHome);
    expect(await chosen(), 'tr_ada');
    // Otomatik okuma ayarı değişmez.
    expect((await SpeechSettingsStore.instance.load()).autoRead, isTrue);
  });

  testWidgets('alınmış ya da ücretsiz ses girişte değişmez', (tester) async {
    for (final id in ['de_robot', 'en_emma']) {
      await SpeechSettingsStore.instance.save(SpeechSettings(voiceId: id));
      await tester.pumpWidget(const SizedBox());
      await open(
        tester,
        const Wallet(owned: {'voice:de_robot'}),
        AppStrings.tabHome,
      );
      expect(await chosen(), id);
    }
  });
}

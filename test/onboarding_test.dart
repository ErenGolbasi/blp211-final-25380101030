// Kurulumlu tanıtım (SPEC 1.29, K21).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_fonts.dart';
import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/main.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/onboarding_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/theme_settings.dart';

import 'helpers.dart';

/// Kaç kez kaydedildiğini sayan, istenirse okunamayan depo.
class _CountingStore extends InMemoryProfileStore {
  int saves = 0;
  bool failLoad = false;

  @override
  Future<Set<String>> load(String userId) {
    if (failLoad) throw Exception('okunamadı');
    return super.load(userId);
  }

  @override
  Future<void> save(String userId, Set<String> sensitivityIds) {
    saves++;
    return super.save(userId, sensitivityIds);
  }
}

void main() {
  late _CountingStore store;

  setUp(() {
    AuthService.instance = newAuthService();
    store = _CountingStore();
    ProfileStore.instance = store;
    HistoryStore.instance = InMemoryHistoryStore();
  });

  String userId() => AuthService.instance.currentUser!.id;
  Future<Set<String>> saved() => store.load(userId());

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// Hesabı tamamlama ekranından geçer; tanıtım açılır.
  Future<void> openNewAccount(WidgetTester tester) async {
    final auth = AuthService.instance;
    final email = testEmail('yeni');
    await auth.register(email, testPassword, testPassword);
    testBackend.verifyEmail(email);
    await auth.confirmVerified();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ayşe');
    await tapText(tester, AppStrings.consentText);
    await tapText(tester, AppStrings.continueLabel);
  }

  testWidgets('yeni hesapta seçim yapılır, kaydedilir, Ana sayfa açılır (K21)', (
    tester,
  ) async {
    await openNewAccount(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    expect(find.text(AppStrings.introWelcomeTitle('Ayşe')), findsOneWidget);

    await tapText(tester, AppStrings.continueLabel);
    expect(find.text(AppStrings.introPickTitle), findsOneWidget);
    await tapText(tester, 'Gluten');
    await tapText(tester, 'Vegan');
    await tapText(tester, AppStrings.introContinueWith(2));
    expect(await saved(), {'gluten', 'vegan'});

    expect(find.text(AppStrings.introScanTitle), findsOneWidget);
    await tapText(tester, AppStrings.continueLabel);
    expect(find.text(AppStrings.introColorsTitle), findsOneWidget);
    expect(find.textContaining(AppStrings.checkPackage), findsOneWidget);
    expect(find.text(AppStrings.introSkip), findsNothing);
    await tapText(tester, AppStrings.introStart);

    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('Gluten'), findsWidgets); // Ana sayfadaki seçimler
    expect(store.saves, 1);
  });

  testWidgets('hemen geçilirse hiçbir şey kaydedilmez', (tester) async {
    await openNewAccount(tester);
    await tapText(tester, AppStrings.introSkip);
    expect(find.byType(MainShell), findsOneWidget);
    expect(store.saves, 0);
  });

  testWidgets('seçim yapıp Geç denirse seçim kaybolmaz', (tester) async {
    await openNewAccount(tester);
    await tapText(tester, AppStrings.continueLabel);
    await tapText(tester, 'Süt');
    await tapText(tester, AppStrings.introSkip);
    expect(await saved(), {'milk'});
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('sayfa kaydırılınca da seçim kaydedilir', (tester) async {
    await openNewAccount(tester);
    await tapText(tester, AppStrings.continueLabel);
    await tapText(tester, 'Süt');
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.introScanTitle), findsOneWidget);
    expect(await saved(), {'milk'});
  });

  testWidgets('seçmeden devam edilebilir, düğme bunu söyler', (tester) async {
    await openNewAccount(tester);
    await tapText(tester, AppStrings.continueLabel);
    await tapText(tester, AppStrings.introContinueWith(0));
    expect(find.text(AppStrings.introScanTitle), findsOneWidget);
    expect(store.saves, 0);
  });

  testWidgets('Tümünü göster bütün kategorileri açar', (tester) async {
    await openNewAccount(tester);
    await tapText(tester, AppStrings.continueLabel);
    expect(find.text('Kereviz'), findsNothing);
    await tapText(tester, 'Gluten');
    await tapText(tester, AppStrings.introShowAll);
    for (final group in AppStrings.sensitivityGroups) {
      expect(find.text(group.title), findsOneWidget);
    }
    await tapSensitivity(tester, 'Kereviz');
    await tapText(tester, AppStrings.introContinueWith(2));
    expect(await saved(), {'gluten', 'celery'});
  });

  testWidgets('geri tuşu önceki sayfaya döner', (tester) async {
    await openNewAccount(tester);
    await tapText(tester, AppStrings.continueLabel);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.introWelcomeTitle('Ayşe')), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('var olan seçimlerin üstüne yazılmaz', (tester) async {
    await signIn('yeni');
    await store.save(userId(), {'fish', 'own:tarçın'});
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeSettings.theme(light: false),
        home: OnboardingScreen(onDone: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tapText(tester, AppStrings.continueLabel);
    // Sık seçilenlerde olmasa da seçili madde görünür.
    expect(find.text('Balık'), findsOneWidget);
    await tapText(tester, 'Gluten');
    await tapText(tester, AppStrings.introContinueWith(3));
    expect(await saved(), {'fish', 'own:tarçın', 'gluten'});
  });

  testWidgets('seçimler okunamazsa seçtirmez ve kaydetmez', (tester) async {
    store.failLoad = true;
    await openNewAccount(tester);
    await tapText(tester, AppStrings.continueLabel);
    expect(find.text(AppStrings.introPickFailed), findsOneWidget);
    expect(find.text('Gluten'), findsNothing);
    await tapText(tester, AppStrings.continueLabel);
    expect(find.text(AppStrings.introScanTitle), findsOneWidget);
    expect(store.saves, 0);
  });

  testWidgets('tamamlanmış hesapta açılmaz, Profil\'den açılır', (
    tester,
  ) async {
    await signIn('test1');
    await store.save(userId(), {'gluten'});
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);

    await tester.tap(find.text(AppStrings.tabProfile));
    await tester.pumpAndSettle();
    await tapText(tester, AppStrings.introReplay);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tapText(tester, AppStrings.continueLabel);
    await tapText(tester, 'Yumurta');
    await tapText(tester, AppStrings.introContinueWith(2));
    await tapText(tester, AppStrings.introSkip);

    // Profil yeni seçimi bilir; Kaydet onu geri silmez.
    expect(find.byType(OnboardingScreen), findsNothing);
    await tapText(tester, AppStrings.save);
    expect(await saved(), {'gluten', 'egg'});
  });

  testWidgets('açık temada seçili maddenin yazısı okunur', (tester) async {
    await signIn('yeni');
    await store.save(userId(), {'gluten'});
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeSettings.theme(light: true),
        home: OnboardingScreen(onDone: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tapText(tester, AppStrings.continueLabel);
    final chip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Gluten'),
    );
    // theme_test.dart "seçili öğe" karşıtlığını bu renkle ölçer.
    expect(chip.labelStyle!.color, AppColors.day.text);
    expect(chip.checkmarkColor, AppColors.day.text);
  });

  testWidgets('küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await signIn('uzunkullaniciadi');
    for (final font in appFonts) {
      ThemeSettings.font.value = font;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(font.name),
          theme: ThemeSettings.theme(light: true),
          home: OnboardingScreen(onDone: () {}),
        ),
      );
      await tester.pumpAndSettle();
      await tapText(tester, AppStrings.continueLabel);
      await tapText(tester, AppStrings.introShowAll);
      await tapText(tester, AppStrings.introContinueWith(0));
      await tapText(tester, AppStrings.continueLabel);
      expect(find.text(AppStrings.introStart), findsOneWidget);
      expect(tester.takeException(), isNull, reason: font.name);
    }
    ThemeSettings.font.value = phoneFont;
  });
}

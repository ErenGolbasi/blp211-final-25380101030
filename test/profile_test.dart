// Profil seçimlerinin hesaba bağlı kaydı (K2 ve senaryo 8).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/speech_screen.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';

import 'helpers.dart';

// Kaydederken hata fırlatan sahte depo.
class ThrowingProfileStore implements ProfileStore {
  @override
  Future<Set<String>> load(String userId) async => {};

  @override
  Future<void> save(String userId, Set<String> sensitivityIds) async {
    throw Exception('veritabanı hatası');
  }
}

void main() {
  setUp(() async {
    AuthService.instance = newAuthService();
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    await signIn('ayse');
  });

  // Kabuğu sıfırdan açar ve Profil sekmesine geçer.
  Future<void> openProfile(WidgetTester tester) async {
    // Önce boş ekran: eski kabuğun durumu yeniden kullanılmasın.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const MainShell()),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(AppStrings.tabProfile),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool isChecked(WidgetTester tester, String name) => tester
      .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, name))
      .value!;

  Future<void> check(WidgetTester tester, String name) =>
      tapSensitivity(tester, name);

  // Kategori başlığına dokunup açar.
  Future<void> openGroup(WidgetTester tester, String title) async {
    await tester.ensureVisible(find.text(title));
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  Future<void> addOwn(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), text);
    // Yazınca sayfa kayar; düğmeye kayma bitince dokunulur.
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip(AppStrings.addOwnItem));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(AppStrings.addOwnItem));
    await tester.pumpAndSettle();
  }

  Future<Set<String>> saved() =>
      ProfileStore.instance.load(AuthService.instance.currentUser!.id);

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
  }

  testWidgets('K2: kaydedilen seçimler yeniden açınca işaretli', (
    tester,
  ) async {
    await openProfile(tester);
    await check(tester, 'Gluten');
    await check(tester, 'Vegan');
    await save(tester);
    expect(find.text(AppStrings.saved), findsOneWidget);

    // Çıkış yapıp yeniden giriş: uygulamayı kapatıp açmaya benzer.
    await AuthService.instance.logout();
    await signIn('ayse');
    await openProfile(tester);

    // Kapalı başlıkta seçili sayısı yazar.
    expect(find.text(AppStrings.selectedCount(1)), findsNWidgets(2));
    await openGroup(tester, 'Alerjiler');
    expect(isChecked(tester, 'Gluten'), isTrue);
    expect(isChecked(tester, 'Süt'), isFalse);
    await openGroup(tester, 'Beslenme');
    expect(isChecked(tester, 'Vegan'), isTrue);
    expect(
      await ProfileStore.instance.load(AuthService.instance.currentUser!.id),
      {'gluten', 'vegan'},
    );
  });

  testWidgets('senaryo 8: başka hesap seçimleri görmez', (tester) async {
    await openProfile(tester);
    await check(tester, 'Gluten');
    await save(tester);

    await AuthService.instance.logout();
    await signIn('mehmet');
    await openProfile(tester);

    await openGroup(tester, 'Alerjiler');
    expect(isChecked(tester, 'Gluten'), isFalse);
  });

  testWidgets('Kaydet\'e basılmazsa seçim saklanmaz', (tester) async {
    await openProfile(tester);
    await check(tester, 'Gluten');

    await openProfile(tester);

    await openGroup(tester, 'Alerjiler');
    expect(isChecked(tester, 'Gluten'), isFalse);
  });

  testWidgets('kaydetme hatası mesaj gösterir, düğme açık kalır', (
    tester,
  ) async {
    ProfileStore.instance = ThrowingProfileStore();
    await openProfile(tester);
    await check(tester, 'Gluten');
    await save(tester);

    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
    final button = find.widgetWithText(FilledButton, AppStrings.save);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });

  testWidgets('K10: kendi maddesi eklenir, kaydedilir ve silinir', (
    tester,
  ) async {
    await openProfile(tester);
    await addOwn(tester, 'tarçın, Kivi');
    expect(find.widgetWithText(InputChip, 'Tarçın'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Kivi'), findsOneWidget);
    await save(tester);
    expect(await saved(), {'own:tarçın', 'own:kivi'});

    await openProfile(tester);
    final chip = find.widgetWithText(InputChip, 'Kivi');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: chip, matching: find.byIcon(Icons.close)),
    );
    await tester.pumpAndSettle();
    await save(tester);
    expect(await saved(), {'own:tarçın'});
  });

  testWidgets('aynı madde ikinci kez eklenmez, geçersiz yazı uyarır', (
    tester,
  ) async {
    await openProfile(tester);
    await addOwn(tester, 'tarçın');
    await addOwn(tester, 'TARCIN');
    expect(find.byType(InputChip), findsOneWidget);

    await addOwn(tester, 'su');
    expect(find.text(AppStrings.ownItemInvalid), findsOneWidget);
    expect(find.byType(InputChip), findsOneWidget);

    // Biri geçersizse hiçbiri eklenmez; yazı kutuda kalır.
    await addOwn(tester, 'kivi, su');
    expect(find.text(AppStrings.ownItemInvalid), findsOneWidget);
    expect(find.byType(InputChip), findsOneWidget);
  });

  testWidgets('en çok 30 madde eklenir', (tester) async {
    await openProfile(tester);
    await addOwn(tester, [for (var i = 10; i < 40; i++) 'madde$i'].join(','));
    expect(find.byType(InputChip), findsNWidgets(30));
    await addOwn(tester, 'tarçın');
    expect(find.text(AppStrings.ownItemsFull), findsOneWidget);
    expect(find.byType(InputChip), findsNWidgets(30));
  });

  testWidgets('kutuda kalan yazı Kaydet ile birlikte eklenir', (tester) async {
    await openProfile(tester);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'tarçın');
    await save(tester);
    expect(await saved(), {'own:tarçın'});

    // Geçersiz yazı sessizce kaybolmaz; kaydetme durur.
    await tester.enterText(find.byType(TextField), 'su');
    await save(tester);
    expect(find.text(AppStrings.ownItemInvalid), findsOneWidget);
    expect(await saved(), {'own:tarçın'});
  });

  testWidgets('"Sesli okuma" satırı ses seçme ekranını açar', (tester) async {
    await openProfile(tester);
    await tester.ensureVisible(find.text(AppStrings.speechTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.speechTitle));
    await tester.pumpAndSettle();
    expect(find.byType(SpeechScreen), findsOneWidget);
  });

  testWidgets('kendi maddesi ana sayfadaki seçimlerde görünür', (tester) async {
    await ProfileStore.instance.save(AuthService.instance.currentUser!.id, {
      'gluten',
      'own:tarçın',
    });
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.night(), home: const MainShell()),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Chip, 'Gluten'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Tarçın'), findsOneWidget);
  });
}

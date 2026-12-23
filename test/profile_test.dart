// Profil seçimlerinin hesaba bağlı kaydı (K2 ve senaryo 8).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/app_theme.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/user_store.dart';

// Kaydederken hata fırlatan sahte depo.
class ThrowingProfileStore implements ProfileStore {
  @override
  Future<Set<String>> load(int userId) async => {};

  @override
  Future<void> save(int userId, Set<String> sensitivityIds) async {
    throw Exception('veritabanı hatası');
  }
}

void main() {
  setUp(() async {
    AuthService.instance = AuthService(InMemoryUserStore());
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
    await AuthService.instance.register('ayse', 'Test1234', 'Test1234');
    await AuthService.instance.register('mehmet', 'Test1234', 'Test1234');
    await AuthService.instance.login('ayse', 'Test1234');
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

  Future<void> check(WidgetTester tester, String name) async {
    await tester.scrollUntilVisible(find.text(name), 100);
    await tester.tap(find.text(name));
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
  }

  test('15 hassasiyet var ve kimlikleri benzersiz', () {
    final ids = AppStrings.sensitivities.map((s) => s.id).toSet();
    expect(AppStrings.sensitivities.length, 15);
    expect(ids.length, 15);
  });

  testWidgets('K2: kaydedilen seçimler yeniden açınca işaretli', (
    tester,
  ) async {
    await openProfile(tester);
    await check(tester, 'Gluten');
    await check(tester, 'Vegan');
    await save(tester);
    expect(find.text(AppStrings.saved), findsOneWidget);

    // Çıkış yapıp yeniden giriş: uygulamayı kapatıp açmaya benzer.
    AuthService.instance.logout();
    await AuthService.instance.login('ayse', 'Test1234');
    await openProfile(tester);

    expect(isChecked(tester, 'Gluten'), isTrue);
    expect(isChecked(tester, 'Laktoz'), isFalse);
    await tester.scrollUntilVisible(find.text('Vegan'), 100);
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

    AuthService.instance.logout();
    await AuthService.instance.login('mehmet', 'Test1234');
    await openProfile(tester);

    expect(isChecked(tester, 'Gluten'), isFalse);
  });

  testWidgets('Kaydet\'e basılmazsa seçim saklanmaz', (tester) async {
    await openProfile(tester);
    await check(tester, 'Gluten');

    await openProfile(tester);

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
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/main.dart';
import 'package:okibi/models/user.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';
import 'package:okibi/services/user_store.dart';

// Her işlemde hata fırlatan sahte depo (veritabanı bozulmasını taklit eder).
class ThrowingUserStore implements UserStore {
  @override
  Future<void> saveSession(int? userId) async {
    throw Exception('veritabanı hatası');
  }

  @override
  Future<StoredUser?> findSessionUser() async {
    throw Exception('veritabanı hatası');
  }

  @override
  Future<StoredUser?> findByUsername(String normalizedUsername) async {
    throw Exception('veritabanı hatası');
  }

  @override
  Future<int?> insert({
    required String username,
    required String passwordHash,
    required String salt,
  }) async {
    throw Exception('veritabanı hatası');
  }
}

void main() {
  // Her testte boş, bellekte çalışan bir kullanıcı deposu kullanılır.
  setUp(() {
    AuthService.instance = AuthService(InMemoryUserStore());
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
  });

  // Etiketi verilen yazı kutusunu bulur.
  Finder field(String label) => find.widgetWithText(TextField, label);

  testWidgets('uygulama Giriş ekranıyla açılır', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text(AppStrings.login), findsOneWidget);
    expect(find.text('Okibi · Tema demosu'), findsNothing);
  });

  testWidgets('oturum açıksa Giriş ekranı atlanır', (tester) async {
    await AuthService.instance.register('test1', 'Test1234', 'Test1234');
    await AuthService.instance.login('test1', 'Test1234');

    await tester.pumpWidget(const MyApp(startLoggedIn: true));

    expect(find.byType(MainShell), findsOneWidget);
    expect(find.text(AppStrings.login), findsNothing);
  });

  testWidgets('boş giriş hata gösterir', (tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text(AppStrings.login));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.loginError), findsOneWidget);
  });

  testWidgets('giriş sırasında hata olursa mesaj çıkar, düğme açılır', (
    tester,
  ) async {
    AuthService.instance = AuthService(ThrowingUserStore());
    await tester.pumpWidget(const MyApp());
    await tester.enterText(field(AppStrings.username), 'test1');
    await tester.enterText(field(AppStrings.password), 'Test1234');

    await tester.tap(find.text(AppStrings.login));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('kayıt sırasında hata olursa mesaj çıkar, düğme açılır', (
    tester,
  ) async {
    AuthService.instance = AuthService(ThrowingUserStore());
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text(AppStrings.createAccount));
    await tester.pumpAndSettle();
    await tester.enterText(field(AppStrings.username), 'test1');
    await tester.enterText(field(AppStrings.password), 'Test1234');
    await tester.enterText(field(AppStrings.passwordRepeat), 'Test1234');

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.unexpectedError), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('kayıt → giriş → kabuk', (tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text(AppStrings.createAccount));
    await tester.pumpAndSettle();
    await tester.enterText(field(AppStrings.username), 'test1');
    await tester.enterText(field(AppStrings.password), 'Test1234');
    await tester.enterText(field(AppStrings.passwordRepeat), 'Test1234');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    // Giriş ekranına dönüldü ve bilgi mesajı görünüyor.
    expect(find.text(AppStrings.accountCreated), findsOneWidget);

    await tester.enterText(field(AppStrings.username), 'test1');
    await tester.enterText(field(AppStrings.password), 'Test1234');
    await tester.tap(find.text(AppStrings.login));
    await tester.pumpAndSettle();

    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('şifreler uyuşmuyorsa uyarı', (tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text(AppStrings.createAccount));
    await tester.pumpAndSettle();
    await tester.enterText(field(AppStrings.username), 'test1');
    await tester.enterText(field(AppStrings.password), 'Test1234');
    await tester.enterText(field(AppStrings.passwordRepeat), 'Baska1234');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.passwordsDoNotMatch), findsOneWidget);
  });
}

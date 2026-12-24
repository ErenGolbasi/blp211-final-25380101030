// Testlerin ortak yardımcıları: Firebase'siz hesap ve hızlı giriş.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/services/account_store.dart';
import 'package:okibi/services/auth_backend.dart';
import 'package:okibi/services/auth_service.dart';

const testPassword = 'Test1234';

late InMemoryAuthBackend testBackend;
late InMemoryAccountStore testAccounts;

/// Bellekte çalışan boş hesap servisi.
AuthService newAuthService() {
  testBackend = InMemoryAuthBackend();
  testAccounts = InMemoryAccountStore();
  return AuthService(testBackend, testAccounts);
}

String testEmail(String name) => '$name@example.com';

/// Profil sekmesinde [name] hassasiyetine dokunur; kategorisi kapalıysa açar.
Future<void> tapSensitivity(WidgetTester tester, String name) async {
  if (find.text(name).evaluate().isEmpty) {
    final group = AppStrings.sensitivityGroups.firstWhere(
      (group) => group.items.any((item) => item.name == name),
    );
    await tester.ensureVisible(find.text(group.title));
    await tester.tap(find.text(group.title));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.text(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// En üstteki sayfayı [text] görünene kadar aşağı kaydırır.
Future<void> scrollToText(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    100,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

/// [name] hesabıyla girer; hesap yoksa açar, doğrular ve tamamlar.
Future<void> signIn(String name) async {
  final auth = AuthService.instance;
  final email = testEmail(name);
  try {
    await auth.login(email, testPassword);
  } on AuthFailure {
    await auth.register(email, testPassword, testPassword);
    testBackend.verifyEmail(email);
    await auth.confirmVerified();
    await auth.completeSetup(name);
  }
}

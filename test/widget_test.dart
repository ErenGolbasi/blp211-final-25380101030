// Giriş yolu ekranları: giriş, kayıt, doğrulama, onay ve hesap silme.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/app_strings.dart';
import 'package:okibi/main.dart';
import 'package:okibi/screens/account_setup_screen.dart';
import 'package:okibi/screens/login_screen.dart';
import 'package:okibi/screens/main_shell.dart';
import 'package:okibi/screens/privacy_screen.dart';
import 'package:okibi/screens/verify_email_screen.dart';
import 'package:okibi/services/auth_backend.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/firebase_auth_backend.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';

import 'helpers.dart';

void main() {
  // Her testte boş, bellekte çalışan bir hesap servisi kullanılır.
  setUp(() {
    AuthService.instance = newAuthService();
    ProfileStore.instance = InMemoryProfileStore();
    HistoryStore.instance = InMemoryHistoryStore();
  });

  // Etiketi verilen yazı kutusunu bulur.
  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> login(WidgetTester tester, String password) async {
    await tester.enterText(field(AppStrings.email), testEmail('test1'));
    await tester.enterText(field(AppStrings.password), password);
    await tap(tester, AppStrings.login);
  }

  Future<void> register(
    WidgetTester tester, {
    String repeat = testPassword,
  }) async {
    await tap(tester, AppStrings.createAccount);
    await tester.enterText(field(AppStrings.email), testEmail('test1'));
    await tester.enterText(field(AppStrings.password), testPassword);
    await tester.enterText(field(AppStrings.passwordRepeat), repeat);
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.createAccount),
    );
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String label) =>
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, label))
          .onPressed !=
      null;

  testWidgets('oturum yoksa Giriş, varsa ana kabuk açılır', (tester) async {
    await openApp(tester);
    expect(find.byType(LoginScreen), findsOneWidget);

    await signIn('test1');
    await tester.pumpWidget(const SizedBox());
    await openApp(tester);
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('hesap okunamazsa Tekrar dene çıkar ve çalışır', (tester) async {
    await signIn('test1');
    testAccounts.fail = true;
    await openApp(tester);
    expect(find.text(AppStrings.accountLoadFailed), findsOneWidget);
    expect(find.byType(AccountSetupScreen), findsNothing);

    testAccounts.fail = false;
    await tap(tester, AppStrings.retry);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('doğrulama e-postası gitmezse "gönderdik" denmez', (
    tester,
  ) async {
    await openApp(tester);
    testBackend.failVerification = true;
    await register(tester);
    final email = testEmail('test1');
    expect(find.text(AppStrings.verifyBody(email)), findsNothing);
    expect(find.text(AppStrings.verifyNotSent(email)), findsOneWidget);
    // Gitmeyen e-posta spam'de aranmasın.
    expect(find.text(AppStrings.spamTitle), findsNothing);
    expect(find.text(AppStrings.tooManyRequests), findsOneWidget);

    testBackend.failVerification = false;
    await tap(tester, AppStrings.resend);
    expect(find.text(AppStrings.verifyBody(email)), findsOneWidget);
    expect(find.text(AppStrings.tooManyRequests), findsNothing);
  });

  testWidgets('kayıt → doğrulama → onay → kabuk (K1)', (tester) async {
    await openApp(tester);
    await register(tester);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(find.textContaining(testEmail('test1')), findsOneWidget);
    expect(find.text(AppStrings.spamTitle), findsOneWidget);
    expect(find.text(AppStrings.spamBody), findsOneWidget);

    await tap(tester, AppStrings.verified);
    expect(find.text(AppStrings.notVerifiedYet), findsOneWidget);

    await tap(tester, AppStrings.resend);
    expect(testBackend.verificationsSent, 2);

    testBackend.verifyEmail(testEmail('test1'));
    await tap(tester, AppStrings.verified);
    expect(find.byType(AccountSetupScreen), findsOneWidget);

    // Onay kutusu boş gelir; işaretlenmeden devam edilemez.
    await tester.enterText(field(AppStrings.username), 'Ayşe');
    await tester.pump();
    expect(enabled(tester, AppStrings.continueLabel), isFalse);
    await tap(tester, AppStrings.consentText);
    expect(enabled(tester, AppStrings.continueLabel), isTrue);

    await tap(tester, AppStrings.continueLabel);
    await tap(tester, AppStrings.introSkip); // tanıtım: onboarding_test.dart
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.text('Merhaba, Ayşe'), findsOneWidget);
  });

  testWidgets('yanlış şifre uyarır, doğrusu girer (K1)', (tester) async {
    await signIn('test1');
    await AuthService.instance.logout();
    await openApp(tester);

    await login(tester, 'yanlis123');
    expect(find.text(AppStrings.loginError), findsOneWidget);
    expect(enabled(tester, AppStrings.login), isTrue);

    await login(tester, testPassword);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('boş giriş hata gösterir', (tester) async {
    await openApp(tester);
    await tap(tester, AppStrings.login);
    expect(find.text(AppStrings.loginError), findsOneWidget);
  });

  testWidgets('internet yoksa giriş nedeni yazar', (tester) async {
    testBackend.failWith = AuthError.offline;
    await openApp(tester);
    await login(tester, testPassword);
    expect(find.text(AppStrings.authOffline), findsOneWidget);
    expect(enabled(tester, AppStrings.login), isTrue);
  });

  testWidgets('Google ile ilk giriş onay ekranına gider', (tester) async {
    await openApp(tester);
    await tap(tester, AppStrings.continueWithGoogle);
    expect(find.byType(AccountSetupScreen), findsOneWidget);
  });

  testWidgets('Google penceresi kapatılırsa hata yazmaz', (tester) async {
    testBackend.failWith = AuthError.cancelled;
    await openApp(tester);
    await tap(tester, AppStrings.continueWithGoogle);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(AppStrings.unexpectedError), findsNothing);
  });

  testWidgets('şifre sıfırlama adres ister, sonra gönderir', (tester) async {
    await openApp(tester);
    await tap(tester, AppStrings.forgotPassword);
    expect(find.text(AppStrings.invalidEmail), findsOneWidget);

    await tester.enterText(field(AppStrings.email), testEmail('test1'));
    await tap(tester, AppStrings.forgotPassword);
    expect(find.text(AppStrings.resetSent), findsOneWidget);
    expect(testBackend.resetsSent, [testEmail('test1')]);
  });

  testWidgets('şifreler uyuşmuyorsa uyarı', (tester) async {
    await openApp(tester);
    await register(tester, repeat: 'Baska1234');
    expect(find.text(AppStrings.passwordsDoNotMatch), findsOneWidget);
  });

  testWidgets('aydınlatma metni giriş ekranından açılır', (tester) async {
    await openApp(tester);
    await tap(tester, AppStrings.privacyNotice);
    expect(find.byType(PrivacyScreen), findsOneWidget);
    expect(find.text('Veri sorumlusu'), findsOneWidget);
  });

  testWidgets('Profil: hesap silme şifre ister ve Girişe döner (K8)', (
    tester,
  ) async {
    await signIn('test1');
    await openApp(tester);
    await tap(tester, AppStrings.tabProfile);
    await tester.ensureVisible(find.text(AppStrings.deleteAccount));
    await tester.pumpAndSettle();
    await tap(tester, AppStrings.deleteAccount);
    expect(find.text(AppStrings.deleteAccountTitle), findsOneWidget);

    await tester.enterText(field(AppStrings.password), 'yanlis123');
    await tap(tester, AppStrings.deleteAccount);
    expect(find.text(AppStrings.loginError), findsOneWidget);
    expect(testAccounts.count, 1);

    await tester.enterText(field(AppStrings.password), testPassword);
    await tap(tester, AppStrings.deleteAccount);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(AppStrings.accountDeleted), findsOneWidget);
    expect(testAccounts.count, 0);
  });

  test('Firebase hata kodları çevrilir', () {
    expect(authErrorFromCode('invalid-credential'), AuthError.wrongCredentials);
    expect(authErrorFromCode('email-already-in-use'), AuthError.emailInUse);
    expect(authErrorFromCode('network-request-failed'), AuthError.offline);
    expect(authErrorFromCode('bilinmeyen'), AuthError.unknown);
  });
}

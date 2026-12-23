// Testlerin ortak yardımcıları: Firebase'siz hesap ve hızlı giriş.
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

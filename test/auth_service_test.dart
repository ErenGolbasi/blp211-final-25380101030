// AuthService testleri: Firebase yerine bellekteki sürümler kullanılır.
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/models/result_status.dart';
import 'package:okibi/models/scan_record.dart';
import 'package:okibi/services/account_store.dart';
import 'package:okibi/services/auth_backend.dart';
import 'package:okibi/services/auth_service.dart';
import 'package:okibi/services/history_store.dart';
import 'package:okibi/services/profile_store.dart';

const email = 'test1@example.com';
const password = 'Test1234';

Matcher failsWith(AuthError error) =>
    throwsA(isA<AuthFailure>().having((f) => f.error, 'error', error));

void main() {
  late InMemoryAuthBackend backend;
  late InMemoryAccountStore accounts;
  late InMemoryHistoryStore history;
  late AuthService auth;

  setUp(() {
    backend = InMemoryAuthBackend();
    accounts = InMemoryAccountStore();
    history = InMemoryHistoryStore();
    HistoryStore.instance = history;
    ProfileStore.instance = InMemoryProfileStore();
    auth = AuthService(backend, accounts);
  });

  // Kayıt + doğrulama + kullanıcı adı ve onay.
  Future<void> fullRegister() async {
    await auth.register(email, password, password);
    backend.verifyEmail(email);
    await auth.confirmVerified();
    await auth.completeSetup('test1');
  }

  test('kayıt → doğrulama → hesabı tamamlama → hazır (K1)', () async {
    expect(await auth.step(), AuthStep.signedOut);

    expect(
      await auth.register(email, password, password),
      AuthStep.verifyEmail,
    );
    expect(backend.verificationsSent, 1);
    // Bağlantıya dokunulmadan ilerlenmez.
    expect(await auth.confirmVerified(), AuthStep.verifyEmail);

    backend.verifyEmail(email);
    expect(await auth.confirmVerified(), AuthStep.setup);
    expect(auth.currentUser, isNull);

    expect(await auth.completeSetup('  Test1 '), AuthStep.ready);
    expect(auth.currentUser!.username, 'Test1');
  });

  test('onaydan önce hesaba hiçbir şey yazılmaz', () async {
    await auth.register(email, password, password);
    backend.verifyEmail(email);
    await auth.confirmVerified();
    expect(accounts.count, 0);

    await auth.completeSetup('test1');
    final saved = await accounts.loadAccount(auth.currentUser!.id);
    expect(saved!.consentVersion, consentVersion);
    expect(saved.consentAt, isNotNull);
  });

  test('doğru şifre girer, yanlış şifre girmez (K1)', () async {
    await fullRegister();
    await auth.logout();
    expect(auth.currentUser, isNull);

    await expectLater(
      auth.login(email, 'yanlis123'),
      failsWith(AuthError.wrongCredentials),
    );
    expect(auth.currentUser, isNull);
    expect(await auth.login(' $email ', password), AuthStep.ready);
    expect(auth.currentUser!.username, 'test1');
  });

  test('aynı e-posta ikinci kez kaydolamaz', () async {
    await fullRegister();
    await expectLater(
      auth.register(email, 'Baska1234', 'Baska1234'),
      failsWith(AuthError.emailInUse),
    );
  });

  test('kayıt kuralları sunucuya sorulmadan denetlenir', () async {
    await expectLater(
      auth.register('eposta', password, password),
      failsWith(AuthError.invalidEmail),
    );
    await expectLater(
      auth.register(email, '123', '123'),
      failsWith(AuthError.weakPassword),
    );
    await expectLater(
      auth.register(email, password, 'Test12345'),
      failsWith(AuthError.passwordsDoNotMatch),
    );
    expect(await backend.current(), isNull);
  });

  test('kullanıcı adı 3-30 karakter olmalı', () async {
    await auth.register(email, password, password);
    backend.verifyEmail(email);
    await auth.confirmVerified();
    for (final name in [' ab ', 'a' * 31]) {
      await expectLater(
        auth.completeSetup(name),
        failsWith(AuthError.usernameLength),
      );
    }
    expect(accounts.count, 0);
  });

  test('doğrulama e-postası gitmezse kayıt yine sürer', () async {
    backend.failVerification = true;
    expect(
      await auth.register(email, password, password),
      AuthStep.verifyEmail,
    );
    // Ekran "gönderdik" demesin diye hata saklanır; gönderilince silinir.
    expect(auth.verificationError, AuthError.tooManyRequests);

    backend.failVerification = false;
    await auth.resendVerification();
    expect(auth.verificationError, isNull);
  });

  test('Google ile ilk giriş kullanıcı adı ve onay ister', () async {
    expect(await auth.loginWithGoogle(), AuthStep.setup);
    await auth.completeSetup('ayşe');
    await auth.logout();
    expect(await auth.loginWithGoogle(), AuthStep.ready);
    expect(auth.currentUser!.username, 'ayşe');
  });

  test('uygulama yeniden açılınca oturum sürer', () async {
    await fullRegister();
    final reopened = AuthService(backend, accounts);
    expect(await reopened.step(), AuthStep.ready);
    expect(reopened.currentUser!.username, 'test1');
  });

  test('hesap bilgisi okunamazsa hata verir, kurulum ekranı açılmaz', () async {
    await fullRegister();
    accounts.fail = true;
    await expectLater(
      AuthService(backend, accounts).step(),
      throwsA(isA<Exception>()),
    );
  });

  test(
    'hesap silme: yanlış şifre korur, doğru şifre her şeyi siler (K8)',
    () async {
      await fullRegister();
      final id = auth.currentUser!.id;
      final scan = ScanRecord(
        createdAt: DateTime(2026, 12, 23),
        source: ScanSource.label,
        status: ResultStatus.safe,
        reasons: const [],
      );
      await history.delete(id, await history.add(id, scan));
      await history.add(id, scan);

      await expectLater(
        auth.deleteAccount(password: 'yanlis123'),
        failsWith(AuthError.wrongCredentials),
      );
      expect(await history.list(id), hasLength(1));
      expect(auth.currentUser, isNotNull);

      await auth.deleteAccount(password: password);
      expect(auth.currentUser, isNull);
      expect(await history.list(id), isEmpty);
      expect(history.deletedRecords(id), isEmpty);
      expect(accounts.count, 0);
      await expectLater(
        auth.login(email, password),
        failsWith(AuthError.wrongCredentials),
      );
    },
  );
}

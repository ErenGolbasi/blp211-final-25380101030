// Giriş sistemi arayüzü (e-posta, Google) ve test için bellekte çalışan sürümü.
// Gerçek sürüm: firebase_auth_backend.dart

enum AuthError {
  wrongCredentials,
  emailInUse,
  invalidEmail,
  weakPassword,
  passwordsDoNotMatch,
  usernameLength,
  offline,
  tooManyRequests,

  /// Kullanıcı Google penceresini kapattı; hata yazısı gösterilmez.
  cancelled,
  unknown,
}

/// Ekranda açıklanabilen giriş hatası.
class AuthFailure implements Exception {
  const AuthFailure(this.error);
  final AuthError error;

  @override
  String toString() => 'AuthFailure(${error.name})';
}

/// Giriş sistemindeki hesap. Kullanıcı adı burada değil, AccountStore'dadır.
class AuthAccount {
  const AuthAccount({
    required this.id,
    required this.email,
    required this.emailVerified,
    required this.hasPassword,
  });

  final String id;
  final String email;
  final bool emailVerified;

  /// false: hesap yalnız Google ile açılıyor, şifresi yok.
  final bool hasPassword;
}

abstract class AuthBackend {
  /// Açık oturumun hesabı; oturum yoksa null.
  Future<AuthAccount?> current();

  Future<void> register(String email, String password);
  Future<void> login(String email, String password);
  Future<void> loginWithGoogle();
  Future<void> logout();

  Future<void> sendVerification();

  /// E-posta doğrulandı mı diye sunucuya yeniden sorar.
  Future<void> refresh();

  Future<void> sendPasswordReset(String email);

  /// Silmeden önce kullanıcının gerçekten hesap sahibi olduğunu doğrular.
  /// Şifreli hesapta [password], Google hesabında Google penceresi kullanılır.
  Future<void> reauthenticate({String? password});

  Future<void> deleteAccount();
}

class _FakeAccount {
  _FakeAccount(this.id, this.email, this.password, {this.verified = false});
  final String id;
  final String email;
  final String? password; // null: Google hesabı
  bool verified;
}

/// Testlerde kullanılan, Firebase gerektirmeyen sürüm.
class InMemoryAuthBackend implements AuthBackend {
  final List<_FakeAccount> _accounts = [];
  _FakeAccount? _current;
  int _lastId = 0;

  int verificationsSent = 0;
  final List<String> resetsSent = [];
  bool failVerification = false;

  /// Doluysa her işlem bu hatayı verir (ör. internet yok).
  AuthError? failWith;

  void _check() {
    final error = failWith;
    if (error != null) throw AuthFailure(error);
  }

  /// Kullanıcı e-postadaki bağlantıya dokundu.
  void verifyEmail(String email) =>
      _accounts.firstWhere((a) => a.email == email).verified = true;

  _FakeAccount _find(String email, String? password) => _accounts.firstWhere(
    (a) => a.email == email && a.password == password,
    orElse: () => throw const AuthFailure(AuthError.wrongCredentials),
  );

  @override
  Future<AuthAccount?> current() async {
    final account = _current;
    if (account == null) return null;
    return AuthAccount(
      id: account.id,
      email: account.email,
      emailVerified: account.verified,
      hasPassword: account.password != null,
    );
  }

  @override
  Future<void> register(String email, String password) async {
    _check();
    if (_accounts.any((a) => a.email == email)) {
      throw const AuthFailure(AuthError.emailInUse);
    }
    _current = _FakeAccount('uid${++_lastId}', email, password);
    _accounts.add(_current!);
  }

  @override
  Future<void> login(String email, String password) async {
    _check();
    _current = _find(email, password);
  }

  @override
  Future<void> loginWithGoogle() async {
    _check();
    const email = 'google@example.com';
    if (!_accounts.any((a) => a.email == email)) {
      _accounts.add(
        _FakeAccount('uid${++_lastId}', email, null, verified: true),
      );
    }
    _current = _find(email, null);
  }

  @override
  Future<void> logout() async => _current = null;

  @override
  Future<void> sendVerification() async {
    _check();
    if (failVerification) throw const AuthFailure(AuthError.tooManyRequests);
    verificationsSent++;
  }

  @override
  Future<void> refresh() async => _check();

  @override
  Future<void> sendPasswordReset(String email) async {
    _check();
    resetsSent.add(email);
  }

  @override
  Future<void> reauthenticate({String? password}) async {
    _check();
    if (_current!.password != password) {
      throw const AuthFailure(AuthError.wrongCredentials);
    }
  }

  @override
  Future<void> deleteAccount() async {
    _check();
    _accounts.remove(_current);
    _current = null;
  }
}

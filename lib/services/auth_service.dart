// Hesap servisi: kayıt, giriş, çıkış ve o an giriş yapmış kullanıcı.
import '../models/user.dart';
import 'auth_rules.dart';
import 'sqflite_user_store.dart';
import 'user_store.dart';

enum RegisterResult {
  success,
  usernameTaken,
  usernameTooShort,
  passwordTooShort,
  passwordsDoNotMatch,
}

class AuthService {
  AuthService(this._store);

  final UserStore _store;

  // Final değil: testlerde sahte depoyla değiştirilebilir.
  static AuthService instance = AuthService(SqfliteUserStore());

  User? _currentUser;
  User? get currentUser => _currentUser;

  Future<RegisterResult> register(
    String username,
    String password,
    String confirm,
  ) async {
    final error = validateRegistration(username, password, confirm);
    if (error != null) {
      switch (error) {
        case RegistrationError.usernameTooShort:
          return RegisterResult.usernameTooShort;
        case RegistrationError.passwordTooShort:
          return RegisterResult.passwordTooShort;
        case RegistrationError.passwordsDoNotMatch:
          return RegisterResult.passwordsDoNotMatch;
      }
    }
    final salt = generateSalt();
    final id = await _store.insert(
      username: normalizeUsername(username),
      passwordHash: hashPassword(password, salt),
      salt: salt,
    );
    return id == null ? RegisterResult.usernameTaken : RegisterResult.success;
  }

  /// Başarılıysa kullanıcıyı döndürür ve oturumu açar; değilse null.
  Future<User?> login(String username, String password) async {
    _currentUser = null; // Başarısız girişte eski oturum kalmasın.
    final stored = await _store.findByUsername(normalizeUsername(username));
    if (stored == null) return null;
    if (hashPassword(password, stored.salt) != stored.passwordHash) {
      return null;
    }
    _currentUser = User(id: stored.id, username: stored.username);
    // Uygulama yeniden açılınca şifre sorulmasın diye oturum kaydedilir.
    await _store.saveSession(stored.id);
    return _currentUser;
  }

  /// Açılışta çağrılır: önceki oturum açık kaldıysa kullanıcıyı geri getirir.
  Future<User?> restoreSession() async {
    final stored = await _store.findSessionUser();
    if (stored == null) return null;
    _currentUser = User(id: stored.id, username: stored.username);
    return _currentUser;
  }

  Future<void> logout() async {
    _currentUser = null;
    await _store.saveSession(null);
  }
}

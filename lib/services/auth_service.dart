// Hesap servisi: kayıt, giriş, çıkış, hesap silme ve o anki kullanıcı.
// Hangi ekranın açılacağına step() karar verir.
import '../models/user.dart';
import 'account_store.dart';
import 'auth_backend.dart';
import 'auth_rules.dart';
import 'firebase_auth_backend.dart';
import 'firestore_account_store.dart';
import 'history_store.dart';

/// Kullanıcının giriş yolunda bulunduğu yer.
enum AuthStep {
  /// Oturum yok: Giriş ekranı.
  signedOut,

  /// E-posta henüz doğrulanmadı.
  verifyEmail,

  /// Kullanıcı adı ve açık rıza bekleniyor.
  setup,

  /// Hazır: ana kabuk açılır.
  ready,
}

class AuthService {
  AuthService(this._backend, this._accounts);

  final AuthBackend _backend;
  final AccountStore _accounts;

  // Final değil: testlerde bellekteki sürümlerle değiştirilebilir.
  static AuthService instance = AuthService(
    FirebaseAuthBackend(),
    FirestoreAccountStore.instance,
  );

  User? _currentUser;

  /// Yalnız hesap tamamen hazırsa dolu.
  User? get currentUser => _currentUser;

  /// Son doğrulama e-postası gönderilemediyse nedeni; gönderildiyse null.
  AuthError? get verificationError => _verificationError;
  AuthError? _verificationError;

  /// Açık oturumun e-postası ve türü; oturum yoksa null.
  Future<AuthAccount?> account() => _backend.current();

  /// Oturumun durumuna bakar. Hesap belgesi okunamazsa hata verir.
  Future<AuthStep> step() async {
    _currentUser = null;
    final auth = await _backend.current();
    if (auth == null) return AuthStep.signedOut;
    if (!auth.emailVerified) return AuthStep.verifyEmail;
    final saved = await _accounts.loadAccount(auth.id);
    if (saved == null) return AuthStep.setup;
    _currentUser = User(id: auth.id, username: saved.username);
    return AuthStep.ready;
  }

  Future<AuthStep> register(
    String email,
    String password,
    String confirm,
  ) async {
    final address = email.trim();
    if (!looksLikeEmail(address)) {
      throw const AuthFailure(AuthError.invalidEmail);
    }
    if (password.length < minPasswordLength) {
      throw const AuthFailure(AuthError.weakPassword);
    }
    if (password != confirm) {
      throw const AuthFailure(AuthError.passwordsDoNotMatch);
    }
    await _backend.register(address, password);
    try {
      await resendVerification();
    } on AuthFailure catch (e) {
      // Hesap açıldı; sonraki ekran nedeni ve "Tekrar gönder"i gösterir.
      _verificationError = e.error;
    }
    return step();
  }

  Future<AuthStep> login(String email, String password) async {
    final address = email.trim();
    if (!looksLikeEmail(address) || password.isEmpty) {
      throw const AuthFailure(AuthError.wrongCredentials);
    }
    await _backend.login(address, password);
    return step();
  }

  Future<AuthStep> loginWithGoogle() async {
    await _backend.loginWithGoogle();
    return step();
  }

  Future<void> resendVerification() async {
    await _backend.sendVerification();
    _verificationError = null;
  }

  /// "Doğruladım" düğmesi: sunucuya yeniden sorar.
  Future<AuthStep> confirmVerified() async {
    await _backend.refresh();
    return step();
  }

  Future<void> sendPasswordReset(String email) async {
    final address = email.trim();
    if (!looksLikeEmail(address)) {
      throw const AuthFailure(AuthError.invalidEmail);
    }
    await _backend.sendPasswordReset(address);
  }

  /// Kullanıcı adını kaydeder. Yalnız açık rıza kutusu işaretliyken çağrılır.
  Future<AuthStep> completeSetup(String username) async {
    final name = cleanUsername(username);
    if (!isValidUsername(name)) {
      throw const AuthFailure(AuthError.usernameLength);
    }
    final auth = await _backend.current();
    if (auth == null) return AuthStep.signedOut;
    await _accounts.createAccount(auth.id, name);
    return step();
  }

  Future<void> logout() async {
    _currentUser = null;
    _verificationError = null;
    await _closeStores();
    await _backend.logout();
  }

  /// Hesabı ve hesaptaki bütün verileri kalıcı olarak siler.
  Future<void> deleteAccount({String? password}) async {
    // Önce kimlik: yanlış şifrede hiçbir şey silinmez.
    await _backend.reauthenticate(password: password);
    final id = (await _backend.current())!.id;
    await HistoryStore.instance.deleteAll(id);
    await _accounts.deleteAccount(id);
    await _closeStores();
    // Giriş hesabı en son: o gidince verilere erişim de biter.
    await _backend.deleteAccount();
    _currentUser = null;
  }

  Future<void> _closeStores() async {
    await HistoryStore.instance.close();
    await _accounts.close();
  }
}

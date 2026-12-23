// AuthBackend'in gerçek sürümü: Firebase Authentication ve Google ile giriş.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_backend.dart';

class FirebaseAuthBackend implements AuthBackend {
  // Getter: Firebase, main() içinde başlatıldıktan sonra istenir.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  // Google paketi uygulama boyunca bir kez hazırlanır.
  Future<void>? _googleReady;

  @override
  Future<AuthAccount?> current() async {
    // İlk olay, telefonda kayıtlı oturum okununca gelir.
    await _auth.authStateChanges().first;
    final user = _auth.currentUser;
    if (user == null) return null;
    return AuthAccount(
      id: user.uid,
      email: user.email ?? '',
      emailVerified: user.emailVerified,
      hasPassword: _hasPassword(user),
    );
  }

  bool _hasPassword(User user) =>
      user.providerData.any((p) => p.providerId == 'password');

  @override
  Future<void> register(String email, String password) => _guard(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> login(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> loginWithGoogle() =>
      _guard(() async => _auth.signInWithCredential(await _askGoogle()));

  // Telefonun Google hesabı penceresini açar.
  Future<AuthCredential> _askGoogle() async {
    await (_googleReady ??= GoogleSignIn.instance.initialize());
    final google = await GoogleSignIn.instance.authenticate();
    return GoogleAuthProvider.credential(
      idToken: google.authentication.idToken,
    );
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
    // Sonraki girişte hesap yeniden sorulsun. Google ile girilmediyse gerekmez;
    // hata verirse çıkış yine tamamdır.
    if (_googleReady != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  @override
  Future<void> sendVerification() => _guard(() async {
    await _auth.setLanguageCode('tr');
    await _auth.currentUser!.sendEmailVerification();
  });

  @override
  Future<void> refresh() => _guard(() async {
    await _auth.currentUser?.reload();
    // Firestore kuralları "doğrulandı" bilgisini jetondan okur; jeton yenilenir.
    await _auth.currentUser?.getIdToken(true);
  });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() async {
    await _auth.setLanguageCode('tr');
    await _auth.sendPasswordResetEmail(email: email);
  });

  @override
  Future<void> reauthenticate({String? password}) => _guard(() async {
    final user = _auth.currentUser!;
    final credential = _hasPassword(user)
        ? EmailAuthProvider.credential(
            email: user.email!,
            password: password ?? '',
          )
        : await _askGoogle();
    await user.reauthenticateWithCredential(credential);
  });

  @override
  Future<void> deleteAccount() => _guard(() => _auth.currentUser!.delete());

  // Firebase ve Google hatalarını uygulamanın kendi hatasına çevirir.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(authErrorFromCode(e.code));
    } on GoogleSignInException catch (e) {
      throw AuthFailure(
        e.code == GoogleSignInExceptionCode.canceled
            ? AuthError.cancelled
            : AuthError.unknown,
      );
    }
  }
}

/// Firebase hata kodunun uygulamadaki karşılığı.
AuthError authErrorFromCode(String code) => switch (code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' ||
  'user-disabled' ||
  'user-mismatch' ||
  'missing-password' => AuthError.wrongCredentials,
  'email-already-in-use' => AuthError.emailInUse,
  'invalid-email' || 'missing-email' => AuthError.invalidEmail,
  'weak-password' => AuthError.weakPassword,
  'network-request-failed' => AuthError.offline,
  'too-many-requests' => AuthError.tooManyRequests,
  _ => AuthError.unknown,
};

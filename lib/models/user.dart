// Giriş yapmış kullanıcı: ekranlarda görünen hesap (e-posta ve şifre içermez).

class User {
  const User({required this.id, required this.username});

  /// Firebase'in hesaba verdiği kimlik (uid).
  final String id;
  final String username;
}

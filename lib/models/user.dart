// Kullanıcı modelleri: User ekranlarda görünen hesap, StoredUser veritabanındaki kayıt.

/// Giriş yapmış kullanıcı (şifre bilgisi içermez).
class User {
  final int id;
  final String username;
  const User({required this.id, required this.username});
}

/// Veritabanında saklanan kullanıcı satırı: şifre özeti ve tuz dahil.
class StoredUser {
  final int id;
  final String username;
  final String passwordHash;
  final String salt;
  const StoredUser({
    required this.id,
    required this.username,
    required this.passwordHash,
    required this.salt,
  });
}

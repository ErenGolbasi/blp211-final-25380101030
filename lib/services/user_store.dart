// Kullanıcı deposu arayüzü ve test için bellekte çalışan sürümü.
import '../models/user.dart';

abstract class UserStore {
  /// Kullanıcıyı (normalize edilmiş) adıyla bulur; yoksa null.
  Future<StoredUser?> findByUsername(String normalizedUsername);

  /// Yeni kullanıcı ekler, id döndürür. Ad alınmışsa null döner.
  Future<int?> insert({
    required String username,
    required String passwordHash,
    required String salt,
  });

  /// Açık oturumu kaydeder; null verilirse oturum silinir. Şifre saklanmaz.
  Future<void> saveSession(int? userId);

  /// Açık oturumun kullanıcısı; oturum yoksa null.
  Future<StoredUser?> findSessionUser();
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryUserStore implements UserStore {
  final List<StoredUser> _users = [];
  int? _sessionUserId;

  @override
  Future<void> saveSession(int? userId) async => _sessionUserId = userId;

  @override
  Future<StoredUser?> findSessionUser() async {
    for (final user in _users) {
      if (user.id == _sessionUserId) return user;
    }
    return null;
  }

  @override
  Future<StoredUser?> findByUsername(String normalizedUsername) async {
    for (final user in _users) {
      if (user.username == normalizedUsername) return user;
    }
    return null;
  }

  @override
  Future<int?> insert({
    required String username,
    required String passwordHash,
    required String salt,
  }) async {
    if (await findByUsername(username) != null) return null;
    final id = _users.length + 1;
    _users.add(
      StoredUser(
        id: id,
        username: username,
        passwordHash: passwordHash,
        salt: salt,
      ),
    );
    return id;
  }
}

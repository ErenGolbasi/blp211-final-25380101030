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
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryUserStore implements UserStore {
  final List<StoredUser> _users = [];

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

// UserStore'un gerçek SQLite uygulaması (telefonda kullanılır).
import 'package:sqflite/sqflite.dart';

import '../models/user.dart';
import 'database_service.dart';
import 'user_store.dart';

class SqfliteUserStore implements UserStore {
  @override
  Future<StoredUser?> findByUsername(String normalizedUsername) async {
    final db = await DatabaseService.instance.database;
    final rows = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [normalizedUsername],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  // Tablo satırını nesneye çevirir.
  StoredUser _fromRow(Map<String, Object?> row) {
    return StoredUser(
      id: row['id'] as int,
      username: row['username'] as String,
      passwordHash: row['password_hash'] as String,
      salt: row['salt'] as String,
    );
  }

  @override
  Future<void> saveSession(int? userId) async {
    final db = await DatabaseService.instance.database;
    if (userId == null) {
      await db.delete('session');
      return;
    }
    // Tabloda tek satır vardır (id = 1); yeni giriş eskisinin yerine yazılır.
    await db.insert('session', {
      'id': 1,
      'user_id': userId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<StoredUser?> findSessionUser() async {
    final db = await DatabaseService.instance.database;
    final rows = await db.rawQuery(
      'SELECT users.* FROM session JOIN users ON users.id = session.user_id',
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  @override
  Future<int?> insert({
    required String username,
    required String passwordHash,
    required String salt,
  }) async {
    final db = await DatabaseService.instance.database;
    try {
      return await db.insert('users', {
        'username': username,
        'password_hash': passwordHash,
        'salt': salt,
        'created_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.abort);
    } on DatabaseException catch (e) {
      // Aynı kullanıcı adı varsa null döner; başka hatalar yukarı fırlatılır.
      if (e.isUniqueConstraintError()) return null;
      rethrow;
    }
  }
}

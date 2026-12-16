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
    if (rows.isEmpty) return null;
    final row = rows.first;
    return StoredUser(
      id: row['id'] as int,
      username: row['username'] as String,
      passwordHash: row['password_hash'] as String,
      salt: row['salt'] as String,
    );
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

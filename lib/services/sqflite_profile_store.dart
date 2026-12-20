// ProfileStore'un gerçek SQLite uygulaması (telefonda kullanılır).
import 'database_service.dart';
import 'profile_store.dart';

class SqfliteProfileStore implements ProfileStore {
  @override
  Future<Set<String>> load(int userId) async {
    final db = await DatabaseService.instance.database;
    final rows = await db.query(
      'profile_selections',
      columns: ['sensitivity_id'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return {for (final row in rows) row['sensitivity_id'] as String};
  }

  @override
  Future<void> save(int userId, Set<String> sensitivityIds) async {
    final db = await DatabaseService.instance.database;
    // Silme ve ekleme tek işlemde: yarıda hata olursa hiçbiri uygulanmaz.
    await db.transaction((txn) async {
      await txn.delete(
        'profile_selections',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      for (final id in sensitivityIds) {
        await txn.insert('profile_selections', {
          'user_id': userId,
          'sensitivity_id': id,
        });
      }
    });
  }
}

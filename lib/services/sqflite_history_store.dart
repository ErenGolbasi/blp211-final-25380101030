// HistoryStore'un gerçek SQLite uygulaması (telefonda kullanılır).
import 'package:flutter/foundation.dart';

import '../models/scan_record.dart';
import 'database_service.dart';
import 'history_store.dart';

class SqfliteHistoryStore implements HistoryStore {
  // `scans` ve `deleted_scans` tablolarının ortak sütunları.
  static const String _columns =
      'id, user_id, created_at, source, product_name, status, findings, '
      'analyzed_text';
  final ValueNotifier<int> _changes = ValueNotifier(0);

  @override
  ValueListenable<int> get changes => _changes;

  @override
  Future<int> add(int userId, ScanRecord record) async {
    final db = await DatabaseService.instance.database;
    final id = await db.insert('scans', {
      'user_id': userId,
      'created_at': record.createdAt.toIso8601String(),
      'source': record.source.name,
      'product_name': record.productName,
      'status': record.status.name,
      'findings': record.toSnapshot(),
      // Okunan ham metin saklanmaz (KVKK).
      'analyzed_text': null,
    });
    _changes.value++;
    return id;
  }

  @override
  Future<void> rename(int userId, int id, String name) async {
    final db = await DatabaseService.instance.database;
    await db.update(
      'scans',
      {'product_name': name},
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    _changes.value++;
  }

  @override
  Future<List<ScanRecord>> list(int userId) async {
    final db = await DatabaseService.instance.database;
    final rows = await db.query(
      'scans',
      where: 'user_id = ?',
      whereArgs: [userId],
      // Numara her eklemede büyür: büyük numara daha yeni kayıttır.
      orderBy: 'id DESC',
    );
    // Bozuk satırlar (null) listeye alınmaz.
    return rows.map(ScanRecord.fromRow).whereType<ScanRecord>().toList();
  }

  @override
  Future<void> delete(int userId, int id) =>
      // user_id koşulu: başka hesabın kaydı silinemez.
      _moveToDeleted('id = ? AND user_id = ?', [id, userId]);

  @override
  Future<void> clear(int userId) => _moveToDeleted('user_id = ?', [userId]);

  // Satırlar silinmez, `deleted_scans` tablosuna taşınır. transaction: kopyalama
  // ve silme birlikte olur; biri başarısız olursa ikisi de geri alınır.
  Future<void> _moveToDeleted(String where, List<Object?> args) async {
    final db = await DatabaseService.instance.database;
    await db.transaction((txn) async {
      await txn.rawInsert(
        'INSERT INTO deleted_scans($_columns, deleted_at) '
        'SELECT $_columns, ? FROM scans WHERE $where',
        [DateTime.now().toIso8601String(), ...args],
      );
      await txn.delete('scans', where: where, whereArgs: args);
    });
    _changes.value++;
  }
}

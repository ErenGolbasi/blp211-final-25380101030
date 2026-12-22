// HistoryStore'un gerçek SQLite uygulaması (telefonda kullanılır).
import 'package:flutter/foundation.dart';

import '../models/scan_record.dart';
import 'database_service.dart';
import 'history_store.dart';

class SqfliteHistoryStore implements HistoryStore {
  final ValueNotifier<int> _changes = ValueNotifier(0);

  @override
  ValueListenable<int> get changes => _changes;

  @override
  Future<void> add(int userId, ScanRecord record) async {
    final db = await DatabaseService.instance.database;
    await db.insert('scans', {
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
  Future<void> delete(int userId, int id) async {
    final db = await DatabaseService.instance.database;
    // user_id koşulu: başka hesabın kaydı silinemez.
    await db.delete(
      'scans',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    _changes.value++;
  }

  @override
  Future<void> clear(int userId) async {
    final db = await DatabaseService.instance.database;
    await db.delete('scans', where: 'user_id = ?', whereArgs: [userId]);
    _changes.value++;
  }
}

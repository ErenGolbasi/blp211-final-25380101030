// Geçmiş deposu arayüzü ve test için bellekte çalışan sürümü.
import 'package:flutter/foundation.dart';

import '../models/scan_record.dart';
import 'sqflite_history_store.dart';

abstract class HistoryStore {
  // Final değil: testlerde sahte depoyla değiştirilebilir.
  static HistoryStore instance = SqfliteHistoryStore();

  /// Her değişiklikte artar; dinleyen ekran listesini yeniler.
  ValueListenable<int> get changes;

  /// Kullanıcının geçmişine yeni kayıt ekler.
  Future<void> add(int userId, ScanRecord record);

  /// Kullanıcının kayıtları, en yeni önce.
  Future<List<ScanRecord>> list(int userId);

  /// Kullanıcının tek bir kaydını siler.
  Future<void> delete(int userId, int id);

  /// Kullanıcının bütün geçmişini siler.
  Future<void> clear(int userId);
}

/// Sonucu geçmişe yazar. Yazılamazsa hata yutulur: sonuç yine gösterilmeli.
Future<void> addToHistory(int userId, ScanRecord record) async {
  try {
    await HistoryStore.instance.add(userId, record);
  } catch (e) {
    if (kDebugMode) debugPrint('Geçmişe kaydedilemedi: ${e.runtimeType}');
  }
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryHistoryStore implements HistoryStore {
  // Kullanıcı numarası → o kullanıcının kayıtları (eskiden yeniye).
  final Map<int, List<ScanRecord>> _records = {};
  final ValueNotifier<int> _changes = ValueNotifier(0);
  int _lastId = 0;

  @override
  ValueListenable<int> get changes => _changes;

  @override
  Future<void> add(int userId, ScanRecord record) async {
    // Gerçek veritabanı gibi her kayda yeni bir numara verilir.
    _records.putIfAbsent(userId, () => []).add(
      ScanRecord(
        id: ++_lastId,
        createdAt: record.createdAt,
        source: record.source,
        productName: record.productName,
        status: record.status,
        reasons: record.reasons,
        claims: record.claims,
        footnotes: record.footnotes,
      ),
    );
    _changes.value++;
  }

  @override
  Future<List<ScanRecord>> list(int userId) async =>
      (_records[userId] ?? const <ScanRecord>[]).reversed.toList();

  @override
  Future<void> delete(int userId, int id) async {
    _records[userId]?.removeWhere((record) => record.id == id);
    _changes.value++;
  }

  @override
  Future<void> clear(int userId) async {
    _records.remove(userId);
    _changes.value++;
  }
}

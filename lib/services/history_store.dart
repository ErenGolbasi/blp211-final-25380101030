// Geçmiş deposu arayüzü ve test için bellekte çalışan sürümü.
import 'package:flutter/foundation.dart';

import '../models/scan_record.dart';
import 'sqflite_history_store.dart';

abstract class HistoryStore {
  // Final değil: testlerde sahte depoyla değiştirilebilir.
  static HistoryStore instance = SqfliteHistoryStore();

  /// Her değişiklikte artar; dinleyen ekran listesini yeniler.
  ValueListenable<int> get changes;

  /// Kullanıcının geçmişine yeni kayıt ekler; kaydın numarasını döner.
  Future<int> add(int userId, ScanRecord record);

  /// Kullanıcının bir kaydına ürün adı yazar.
  Future<void> rename(int userId, int id, String name);

  /// Kullanıcının kayıtları, en yeni önce.
  Future<List<ScanRecord>> list(int userId);

  /// Kaydı geçmişten kaldırır. Veritabanında "silinenler" tablosunda kalır.
  Future<void> delete(int userId, int id);

  /// Bütün geçmişi kaldırır; kayıtlar "silinenler" tablosunda kalır.
  Future<void> clear(int userId);
}

/// Sonucu geçmişe yazar ve kaydın numarasını döner.
/// Yazılamazsa null döner, hata yutulur: sonuç yine gösterilmeli.
Future<int?> addToHistory(int userId, ScanRecord record) async {
  try {
    return await HistoryStore.instance.add(userId, record);
  } catch (e) {
    if (kDebugMode) debugPrint('Geçmişe kaydedilemedi: ${e.runtimeType}');
    return null;
  }
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryHistoryStore implements HistoryStore {
  // Kullanıcı numarası → o kullanıcının kayıtları (eskiden yeniye).
  final Map<int, List<ScanRecord>> _records = {};
  // Silinenler: gerçek veritabanındaki `deleted_scans` tablosunun karşılığı.
  final Map<int, List<ScanRecord>> _deleted = {};
  final ValueNotifier<int> _changes = ValueNotifier(0);
  int _lastId = 0;

  @override
  ValueListenable<int> get changes => _changes;

  @override
  Future<int> add(int userId, ScanRecord record) async {
    // Gerçek veritabanı gibi her kayda yeni bir numara verilir.
    final id = ++_lastId;
    _records.putIfAbsent(userId, () => []).add(record.copyWith(id: id));
    _changes.value++;
    return id;
  }

  @override
  Future<void> rename(int userId, int id, String name) async {
    final records = _records[userId] ?? [];
    final index = records.indexWhere((record) => record.id == id);
    if (index < 0) return;
    records[index] = records[index].copyWith(productName: name);
    _changes.value++;
  }

  /// Yalnız testler için: silinen kayıtlar (silinme sırasıyla).
  List<ScanRecord> deletedRecords(int userId) =>
      List.unmodifiable(_deleted[userId] ?? const <ScanRecord>[]);

  @override
  Future<List<ScanRecord>> list(int userId) async =>
      (_records[userId] ?? const <ScanRecord>[]).reversed.toList();

  @override
  Future<void> delete(int userId, int id) async {
    final records = _records[userId] ?? [];
    final index = records.indexWhere((record) => record.id == id);
    if (index >= 0) {
      _deleted.putIfAbsent(userId, () => []).add(records.removeAt(index));
    }
    _changes.value++;
  }

  @override
  Future<void> clear(int userId) async {
    final records = _records.remove(userId) ?? [];
    _deleted.putIfAbsent(userId, () => []).addAll(records);
    _changes.value++;
  }
}

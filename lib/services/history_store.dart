// Geçmiş deposu arayüzü ve test için bellekte çalışan sürümü.
import 'package:flutter/foundation.dart';

import '../models/scan_record.dart';
import 'firestore_history_store.dart';

abstract class HistoryStore {
  // Final değil: testlerde sahte depoyla değiştirilebilir.
  static HistoryStore instance = FirestoreHistoryStore();

  /// Her değişiklikte artar; dinleyen ekran listesini yeniler.
  ValueListenable<int> get changes;

  /// Kullanıcının geçmişine yeni kayıt ekler; kaydın numarasını döner.
  Future<String> add(String userId, ScanRecord record);

  /// Kullanıcının bir kaydına ürün adı yazar.
  Future<void> rename(String userId, String id, String name);

  /// Kaydı Güvenli ürünlerim'e ekler ya da çıkarır.
  Future<void> setFavorite(String userId, String id, bool favorite);

  /// Kullanıcının kayıtları, en yeni önce.
  Future<List<ScanRecord>> list(String userId);

  /// Kaydı geçmişten kaldırır. Hesabın "silinenler" bölümünde kalır.
  Future<void> delete(String userId, String id);

  /// Favoriler dışındaki geçmişi kaldırır; kayıtlar "silinenler"de kalır.
  Future<void> clear(String userId);

  /// Hesap silinirken: silinenler dahil bütün kayıtları kalıcı olarak siler.
  Future<void> deleteAll(String userId);

  /// Çıkışta çağrılır: açık dinleyiciler kapanır.
  Future<void> close();
}

/// Sonucu geçmişe yazar ve kaydın numarasını döner.
/// Yazılamazsa null döner, hata yutulur: sonuç yine gösterilmeli.
Future<String?> addToHistory(String userId, ScanRecord record) async {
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
  final Map<String, List<ScanRecord>> _records = {};
  // Silinenler: Firestore'daki `deleted_scans` bölümünün karşılığı.
  final Map<String, List<ScanRecord>> _deleted = {};
  final ValueNotifier<int> _changes = ValueNotifier(0);
  int _lastId = 0;

  @override
  ValueListenable<int> get changes => _changes;

  @override
  Future<String> add(String userId, ScanRecord record) async {
    // Gerçek veritabanı gibi her kayda yeni bir numara verilir.
    final id = '${++_lastId}';
    _records.putIfAbsent(userId, () => []).add(record.copyWith(id: id));
    _changes.value++;
    return id;
  }

  @override
  Future<void> rename(String userId, String id, String name) async =>
      _update(userId, id, (record) => record.copyWith(productName: name));

  @override
  Future<void> setFavorite(String userId, String id, bool favorite) async =>
      _update(userId, id, (record) => record.copyWith(favorite: favorite));

  void _update(String userId, String id, ScanRecord Function(ScanRecord) edit) {
    final records = _records[userId] ?? [];
    final index = records.indexWhere((record) => record.id == id);
    if (index < 0) return;
    records[index] = edit(records[index]);
    _changes.value++;
  }

  /// Yalnız testler için: silinen kayıtlar (silinme sırasıyla).
  List<ScanRecord> deletedRecords(String userId) =>
      List.unmodifiable(_deleted[userId] ?? const <ScanRecord>[]);

  @override
  Future<List<ScanRecord>> list(String userId) async =>
      (_records[userId] ?? const <ScanRecord>[]).reversed.toList();

  @override
  Future<void> delete(String userId, String id) async {
    final records = _records[userId] ?? [];
    final index = records.indexWhere((record) => record.id == id);
    if (index >= 0) {
      _deleted.putIfAbsent(userId, () => []).add(records.removeAt(index));
    }
    _changes.value++;
  }

  @override
  Future<void> clear(String userId) async {
    final records = _records[userId] ?? [];
    final deleted = records.where((record) => !record.favorite).toList();
    records.removeWhere((record) => !record.favorite);
    _deleted.putIfAbsent(userId, () => []).addAll(deleted);
    _changes.value++;
  }

  @override
  Future<void> deleteAll(String userId) async {
    _records.remove(userId);
    _deleted.remove(userId);
    _changes.value++;
  }

  @override
  Future<void> close() async {}
}

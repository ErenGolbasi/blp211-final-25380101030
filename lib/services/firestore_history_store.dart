// HistoryStore'un gerçek sürümü: users/{uid}/scans ve users/{uid}/deleted_scans.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/scan_record.dart';
import 'history_store.dart';

class FirestoreHistoryStore implements HistoryStore {
  static const _timeout = Duration(seconds: 15);
  // Firestore bir toplu yazımda en çok 500 işlem kabul eder.
  static const _batchSize = 200;

  final ValueNotifier<int> _changes = ValueNotifier(0);

  String? _userId; // dinlenen hesap
  StreamSubscription<void>? _subscription;
  Completer<void> _ready = Completer();
  List<ScanRecord> _records = const [];

  @override
  ValueListenable<int> get changes => _changes;

  CollectionReference<Map<String, dynamic>> _collection(
    String userId,
    String name,
  ) => FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection(name);

  CollectionReference<Map<String, dynamic>> _scans(String userId) =>
      _collection(userId, 'scans');

  CollectionReference<Map<String, dynamic>> _deleted(String userId) =>
      _collection(userId, 'deleted_scans');

  // Geçmişi canlı dinler: kendi yazdığımız da başka telefonda yapılan
  // tarama da buraya düşer ve ekranlara haber verilir.
  @override
  Future<List<ScanRecord>> list(String userId) async {
    if (_userId != userId) {
      // Beklenmez: aynı anda iki ekran sorarsa tek dinleyici açılsın.
      unawaited(close());
      _userId = userId;
      _subscription = _scans(userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(_onSnapshot, onError: _onError);
    }
    await _ready.future.timeout(_timeout);
    return List.of(_records);
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    // Bozuk kayıtlar (null) listeye alınmaz.
    _records = snapshot.docs
        .map((doc) => ScanRecord.fromMap(doc.id, doc.data()))
        .whereType<ScanRecord>()
        .toList();
    if (_ready.isCompleted) {
      _changes.value++;
    } else {
      _ready.complete();
    }
  }

  void _onError(Object error) {
    final ready = _ready;
    close(); // sonraki okuma yeniden dener
    if (!ready.isCompleted) ready.completeError(error);
  }

  @override
  Future<void> close() async {
    final subscription = _subscription;
    _userId = null;
    _subscription = null;
    _ready = Completer();
    _records = const [];
    await subscription?.cancel();
  }

  // Yazımlar beklenmez: telefondaki kopya hemen değişir (dinleyici haber verir),
  // sunucuya internet gelince gider. Beklenseydi internetsiz tarama takılırdı.
  void _send(Future<void> write) {
    unawaited(
      write.catchError((Object e) {
        if (kDebugMode) debugPrint('Geçmiş eşitlenemedi: $e');
      }),
    );
  }

  @override
  Future<String> add(String userId, ScanRecord record) async {
    final doc = _scans(userId).doc(); // numarayı telefon üretir
    _send(doc.set(record.toMap()));
    return doc.id;
  }

  @override
  Future<void> rename(String userId, String id, String name) async {
    _send(_scans(userId).doc(id).update({'productName': name}));
  }

  @override
  Future<void> setFavorite(String userId, String id, bool favorite) async {
    _send(_scans(userId).doc(id).update({'favorite': favorite}));
  }

  @override
  Future<void> delete(String userId, String id) async {
    final records = await list(userId);
    _moveToDeleted(userId, records.where((record) => record.id == id));
  }

  @override
  Future<void> clear(String userId) async {
    final records = await list(userId);
    _moveToDeleted(userId, records.where((record) => !record.favorite));
  }

  // batch: kopyalama ve silme birlikte olur; biri olmazsa ikisi de olmaz.
  void _moveToDeleted(String userId, Iterable<ScanRecord> records) {
    final all = records.toList();
    for (var start = 0; start < all.length; start += _batchSize) {
      final batch = FirebaseFirestore.instance.batch();
      for (final record in all.skip(start).take(_batchSize)) {
        batch.set(_deleted(userId).doc(record.id), {
          ...record.toMap(),
          'deletedAt': DateTime.now().millisecondsSinceEpoch,
        });
        batch.delete(_scans(userId).doc(record.id));
      }
      _send(batch.commit());
    }
  }

  @override
  Future<void> deleteAll(String userId) async {
    await close();
    for (final collection in [_scans(userId), _deleted(userId)]) {
      while (true) {
        // Sunucudan okunur: bu telefonda kopyası olmayan kayıt kalmasın.
        final page = await collection
            .limit(_batchSize)
            .get(const GetOptions(source: Source.server))
            .timeout(_timeout);
        if (page.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in page.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit().timeout(_timeout);
      }
    }
  }
}

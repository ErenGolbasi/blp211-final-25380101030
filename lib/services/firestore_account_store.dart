// users/{uid} belgesi: kullanıcı adı, açık rıza, hassasiyet seçimleri ve
// coin cüzdanı.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/sensitivity.dart';
import '../models/shop_item.dart';
import '../models/wallet.dart';
import 'account_store.dart';
import 'profile_store.dart';
import 'wallet_store.dart';

class FirestoreAccountStore implements AccountStore, ProfileStore, WalletStore {
  FirestoreAccountStore._();

  // Üç arayüz aynı belgeyi kullanır; tek nesne, tek dinleyici.
  static final FirestoreAccountStore instance = FirestoreAccountStore._();

  static const _timeout = Duration(seconds: 15);

  String? _userId; // dinlenen hesap
  StreamSubscription<void>? _subscription;
  Completer<void> _ready = Completer();
  Map<String, dynamic>? _data; // belgenin son hali; belge yoksa null
  final ValueNotifier<int> _changes = ValueNotifier(0); // her haberde artar

  DocumentReference<Map<String, dynamic>> _doc(String userId) =>
      FirebaseFirestore.instance.collection('users').doc(userId);

  // Belgeyi dinlemeye başlar ve ilk güvenilir cevabı bekler. Telefonda kopya
  // varsa hemen gelir; başka telefondaki değişiklik de buradan duyulur.
  Future<Map<String, dynamic>?> _read(String userId) async {
    if (_userId != userId) {
      // Beklenmez: aynı anda iki ekran sorarsa tek dinleyici açılsın.
      unawaited(close());
      _userId = userId;
      _subscription = _doc(userId)
          .snapshots(includeMetadataChanges: true)
          .listen(_onSnapshot, onError: _onError);
    }
    await _ready.future.timeout(_timeout);
    return _data;
  }

  void _onSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    // Kopyada yok ama sunucuya da sorulamadı: "yok" demek yanlış olur, beklenir.
    if (!snapshot.exists && snapshot.metadata.isFromCache) return;
    _data = snapshot.data();
    if (!_ready.isCompleted) _ready.complete();
    _changes.value++;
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
    _data = null;
    await subscription?.cancel();
  }

  @override
  Future<Account?> loadAccount(String userId) async {
    final data = await _read(userId);
    if (data == null) return null;
    return Account(
      username: data['username'] as String,
      consentVersion: data['consentVersion'] as int,
      // Sunucu saati; yazım sunucuya ulaşana kadar null olabilir.
      consentAt: (data['consentAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Future<void> createAccount(String userId, String username) async {
    // İnternet yoksa set() bitmez; bu yüzden süre sınırı var.
    await _doc(userId)
        .set({
          'username': username,
          'consentVersion': consentVersion,
          'consentAt': FieldValue.serverTimestamp(),
          'sensitivities': <String>[],
        })
        .timeout(_timeout);
    await close(); // sonraki okuma yeni belgeyle başlar
  }

  @override
  Future<void> deleteAccount(String userId) =>
      _doc(userId).delete().timeout(_timeout);

  @override
  Future<Set<String>> load(String userId) async {
    final data = await _read(userId);
    if (data == null) throw StateError('Hesap belgesi yok');
    return expandLegacyIds((data['sensitivities'] as List).cast<String>());
  }

  @override
  Future<void> save(String userId, Set<String> sensitivityIds) async =>
      _update(userId, {'sensitivities': sensitivityIds.toList()..sort()});

  // Beklenmez: telefondaki kopya hemen değişir, sunucuya internet gelince gider.
  void _update(String userId, Map<String, Object> fields) {
    unawaited(
      _doc(userId).update(fields).catchError((Object e) {
        if (kDebugMode) debugPrint('Hesap eşitlenemedi: $e');
      }),
    );
  }

  @override
  Listenable get walletChanges => _changes;

  @override
  Future<Wallet> loadWallet(String userId) async {
    final data = await _read(userId);
    if (data == null) throw StateError('Hesap belgesi yok');
    // SPEC 1.22 öncesi hesaplarda bu alanlar yoktur.
    List<String> texts(String key) =>
        ((data[key] as List?) ?? const []).cast<String>();
    return Wallet(
      coins: data['coins'] as int? ?? 0,
      owned: texts('owned').toSet(),
      earnedDay: data['earnedDay'] as String?,
      earnedScans: texts('earnedScans'),
    );
  }

  // increment ve arrayUnion: iki telefon aynı anda yazsa da coin kaybolmaz.
  @override
  Future<int> earn(
    String userId, {
    required DateTime now,
    String? barcode,
  }) async {
    final next = (await loadWallet(userId)).earn(now: now, barcode: barcode);
    if (next == null) return 0;
    _update(userId, {
      'coins': FieldValue.increment(coinsPerScan),
      'earnedDay': next.earnedDay!,
      'earnedScans': next.earnedScans,
    });
    return coinsPerScan;
  }

  @override
  Future<void> addTestCoins(String userId) async {
    // Güvenlik kuralları her yazmada yalnız 10 coin artışına izin verir.
    for (var i = 0; i < 10; i++) {
      _update(userId, {'coins': FieldValue.increment(coinsPerScan)});
    }
  }

  @override
  Future<bool> buy(String userId, ShopItem item) async {
    if ((await loadWallet(userId)).buy(item) == null) return false;
    _update(userId, {
      'coins': FieldValue.increment(-item.price),
      'owned': FieldValue.arrayUnion([item.id]),
    });
    return true;
  }
}

// Coin cüzdanı deposu arayüzü ve test için bellekte çalışan sürümü.
// Gerçek sürüm: firestore_account_store.dart (aynı hesap belgesi).

import 'package:flutter/foundation.dart';

import '../models/shop_item.dart';
import '../models/wallet.dart';
import 'firestore_account_store.dart';

abstract class WalletStore {
  // Final değil: testlerde sahte depoyla değiştirilebilir.
  static WalletStore instance = FirestoreAccountStore.instance;

  /// Cüzdan değişince haber verir (başka telefondaki değişiklik dahil).
  Listenable get walletChanges;

  Future<Wallet> loadWallet(String userId);

  /// Taramanın coinini ekler ve kazanılan coini döndürür (0 olabilir).
  Future<int> earn(String userId, {required DateTime now, String? barcode});

  /// Satın alır; coin yetmiyorsa ya da zaten alındıysa false.
  Future<bool> buy(String userId, ShopItem item);

  /// Marketi denemek için 100 coin; yalnız geliştirme sürümünde çağrılır.
  Future<void> addTestCoins(String userId);
}

/// Coin eklenemezse sonuç yine gösterilmelidir; bu yüzden hata yutulur.
Future<int> earnCoins(String userId, {String? barcode}) async {
  try {
    return await WalletStore.instance.earn(
      userId,
      now: DateTime.now(),
      barcode: barcode,
    );
  } catch (e) {
    if (kDebugMode) debugPrint('Coin eklenemedi: ${e.runtimeType}');
    return 0;
  }
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryWalletStore implements WalletStore {
  final Map<String, Wallet> wallets = {};
  final ValueNotifier<int> _changes = ValueNotifier(0);

  /// true: her okuma ve yazma hata verir.
  bool fail = false;

  @override
  Listenable get walletChanges => _changes;

  @override
  Future<Wallet> loadWallet(String userId) async {
    if (fail) throw StateError('okunamadı');
    return wallets[userId] ?? const Wallet();
  }

  bool _save(String userId, Wallet? wallet) {
    if (wallet == null) return false;
    wallets[userId] = wallet;
    _changes.value++;
    return true;
  }

  @override
  Future<int> earn(
    String userId, {
    required DateTime now,
    String? barcode,
  }) async {
    final wallet = await loadWallet(userId);
    final earned = _save(userId, wallet.earn(now: now, barcode: barcode));
    return earned ? coinsPerScan : 0;
  }

  @override
  Future<bool> buy(String userId, ShopItem item) async =>
      _save(userId, (await loadWallet(userId)).buy(item));

  @override
  Future<void> addTestCoins(String userId) async {
    final wallet = await loadWallet(userId);
    _save(
      userId,
      Wallet(
        coins: wallet.coins + 100,
        owned: wallet.owned,
        earnedDay: wallet.earnedDay,
        earnedScans: wallet.earnedScans,
      ),
    );
  }
}

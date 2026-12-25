// Coin cüzdanı ve kazanma/harcama kuralları (SPEC 1.22). Saf Dart.

import 'shop_item.dart';

const int coinsPerScan = 10;
const int dailyScanLimit = 10;

class Wallet {
  const Wallet({
    this.coins = 0,
    this.owned = const {},
    this.earnedDay,
    this.earnedScans = const [],
  });

  final int coins;

  /// Satın alınanların kimlikleri.
  final Set<String> owned;

  /// En son coin kazanılan gün, ör. `2026-12-25`.
  final String? earnedDay;

  /// O gün coin kazandıran taramalar: barkodun numarası ya da `label`.
  final List<String> earnedScans;

  static const _label = 'label';

  static String dayOf(DateTime time) =>
      '${time.year}-${'${time.month}'.padLeft(2, '0')}-'
      '${'${time.day}'.padLeft(2, '0')}';

  /// Bugün coin kazandıran taramalar; gün değiştiyse boş.
  List<String> scansOn(DateTime now) =>
      earnedDay == dayOf(now) ? earnedScans : const [];

  /// Taramadan sonraki cüzdan; bu tarama coin kazandırmıyorsa null.
  Wallet? earn({required DateTime now, String? barcode}) {
    final today = scansOn(now);
    if (today.length >= dailyScanLimit) return null;
    if (barcode != null && today.contains(barcode)) return null;
    return Wallet(
      coins: coins + coinsPerScan,
      owned: owned,
      earnedDay: dayOf(now),
      earnedScans: [...today, barcode ?? _label],
    );
  }

  bool owns(ShopItem item) => owned.contains(item.id);

  /// Almak için eksik coin; yetiyorsa 0.
  int missingFor(ShopItem item) => coins >= item.price ? 0 : item.price - coins;

  /// Satın almadan sonraki cüzdan; coin yetmiyorsa ya da zaten alındıysa null.
  Wallet? buy(ShopItem item) {
    if (owns(item) || missingFor(item) > 0) return null;
    return Wallet(
      coins: coins - item.price,
      owned: {...owned, item.id},
      earnedDay: earnedDay,
      earnedScans: earnedScans,
    );
  }
}

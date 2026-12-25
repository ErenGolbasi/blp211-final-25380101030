// Coin kuralları (SPEC 1.22).
import 'package:flutter_test/flutter_test.dart';

import 'package:okibi/models/shop_item.dart';
import 'package:okibi/models/wallet.dart';
import 'package:okibi/services/wallet_store.dart';

void main() {
  final today = DateTime(2026, 12, 25, 9);
  const ocean = ShopItem(ShopKind.theme, 'okyanus');

  Wallet scan(Wallet wallet, int times, {DateTime? now}) {
    for (var i = 0; i < times; i++) {
      wallet = wallet.earn(now: now ?? today) ?? wallet;
    }
    return wallet;
  }

  test('her tarama 10 coin kazandırır', () {
    expect(const Wallet().earn(now: today)!.coins, 10);
    expect(scan(const Wallet(), 3).coins, 30);
  });

  test('aynı barkod aynı gün bir kez kazandırır', () {
    final first = const Wallet().earn(now: today, barcode: '869')!;
    expect(first.earn(now: today, barcode: '869'), isNull);
    expect(first.earn(now: today, barcode: '870')!.coins, 20);
    final tomorrow = today.add(const Duration(days: 1));
    expect(first.earn(now: tomorrow, barcode: '869')!.coins, 20);
  });

  test('günde en çok 10 tarama kazandırır, ertesi gün yeniden başlar', () {
    final full = scan(const Wallet(), 12);
    expect(full.coins, 100);
    expect(full.scansOn(today), hasLength(10));
    final tomorrow = DateTime(2026, 12, 26);
    expect(full.scansOn(tomorrow), isEmpty);
    expect(scan(full, 1, now: tomorrow).coins, 110);
  });

  test('satın alma fiyatı düşer; yetmezse ya da alınmışsa olmaz', () {
    const poor = Wallet(coins: 190);
    expect(poor.buy(ocean), isNull);
    expect(poor.missingFor(ocean), 10);
    final bought = const Wallet(coins: 250).buy(ocean)!;
    expect(bought.coins, 50);
    expect(bought.owned, {'theme:okyanus'});
    expect(bought.owns(ocean), isTrue);
    expect(
      const Wallet(coins: 900, owned: {'theme:okyanus'}).buy(ocean),
      isNull,
    );
  });

  test('coin eklenemezse hata çıkmaz, 0 döner', () async {
    WalletStore.instance = InMemoryWalletStore()..fail = true;
    expect(await earnCoins('a'), 0);
    WalletStore.instance = InMemoryWalletStore();
    expect(await earnCoins('a', barcode: '869'), 10);
    expect(await earnCoins('a', barcode: '869'), 0);
  });
}

// Coin göstergeleri: sayı rozeti, "+10 coin" yazısı ve cüzdanı dinleyen
// yardımcı.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/wallet.dart';
import '../services/auth_service.dart';
import '../services/wallet_store.dart';

const IconData coinIcon = Icons.toll;

/// Giriş yapan hesabın cüzdanını okur ve her değişiklikte yeniden çizer.
/// Cüzdan okunana kadar null verir; okunamazsa varsa [failed] gösterilir.
class WalletBuilder extends StatefulWidget {
  const WalletBuilder({super.key, required this.builder, this.failed});

  final Widget Function(BuildContext context, Wallet? wallet) builder;
  final Widget? failed;

  @override
  State<WalletBuilder> createState() => _WalletBuilderState();
}

class _WalletBuilderState extends State<WalletBuilder> {
  final WalletStore _store = WalletStore.instance;
  final String? _userId = AuthService.instance.currentUser?.id;
  Wallet? _wallet;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _store.walletChanges.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _store.walletChanges.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final userId = _userId;
    // Çıkış yapılırken gelen haberde başka hesap okunmasın.
    if (userId == null || AuthService.instance.currentUser?.id != userId) {
      return;
    }
    try {
      final wallet = await _store.loadWallet(userId);
      if (mounted) setState(() => _wallet = wallet);
    } catch (_) {
      // Okunamadı: son bilinen sayı kalır.
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final failed = widget.failed;
    return _wallet == null && _failed && failed != null
        ? failed
        : widget.builder(context, _wallet);
  }
}

/// Ana sayfanın üstündeki coin sayısı; dokununca Market açılır.
class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WalletBuilder(
      builder: (context, wallet) {
        if (wallet == null) return const SizedBox.shrink();
        return Semantics(
          button: true,
          label: '${AppStrings.coinsLabel}: ${wallet.coins}',
          excludeSemantics: true,
          onTap: onTap,
          child: InkWell(
            customBorder: context.shape.button,
            onTap: onTap,
            child: SizedBox(
              height: 48,
              child: Center(
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: ShapeDecoration(
                    color: context.colors.glass,
                    shape: context.shape.button.copyWith(
                      side: BorderSide(color: context.colors.border),
                    ),
                  ),
                  child: CoinCount(coins: wallet.coins),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Coin simgesi ve sayı. Sayı değişince eskisinden yenisine sayarak gider.
class CoinCount extends StatelessWidget {
  const CoinCount({super.key, required this.coins, this.size = 15});

  final int coins;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(coinIcon, size: size * 1.25, color: context.colors.cautionFill),
        SizedBox(width: size * .4),
        TweenAnimationBuilder<int>(
          tween: IntTween(end: coins),
          duration: Duration(milliseconds: still ? 0 : 600),
          builder: (context, value, _) => Text(
            '$value',
            style: TextStyle(fontSize: size, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

/// Yeni taramanın sonucunda "+10 coin kazandınız"; zıplayarak belirir.
class CoinsEarned extends StatelessWidget {
  const CoinsEarned({super.key, required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: Center(
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: ShapeDecoration(
            color: context.colors.cautionBg,
            shape: context.shape.button,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(coinIcon, size: 20, color: context.colors.cautionFill),
              const SizedBox(width: 8),
              Text(
                AppStrings.coinsEarned(coins),
                style: TextStyle(
                  color: context.colors.caution,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

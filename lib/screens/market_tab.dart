// Market sekmesi: coin sayısı ve coinle alınan temalar.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_looks.dart';
import '../app_strings.dart';
import '../app_theme.dart';
import '../models/wallet.dart';
import '../services/auth_service.dart';
import '../services/theme_settings.dart';
import '../services/wallet_store.dart';
import '../widgets/coins.dart';
import '../widgets/look_preview.dart';
import '../widgets/notice_dialog.dart';
import '../widgets/stat_bars.dart';

class MarketTab extends StatefulWidget {
  const MarketTab({super.key});

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  bool _buying = false; // çift dokunuşta iki kez alınmasın

  void _showMessage(String text, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text), action: action));

  Future<void> _buy(AppLook look, Wallet wallet) async {
    final name = AppStrings.lookNames[look.name]!;
    final missing = wallet.missingFor(look.item);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => NoticeDialog(
        icon: coinIcon,
        title: missing > 0
            ? AppStrings.notEnoughTitle
            : AppStrings.buyTitle(name),
        messages: [
          missing > 0
              ? AppStrings.coinsMissing(missing)
              : AppStrings.buyBody(
                  look.item.price,
                  wallet.coins - look.item.price,
                ),
        ],
        actions: [
          if (missing == 0)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.buy),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(missing > 0 ? AppStrings.close : AppStrings.cancel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _buying = true);
    var bought = false;
    try {
      bought = await WalletStore.instance.buy(
        AuthService.instance.currentUser!.id,
        look.item,
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() => _buying = false);
    if (!bought) return _showMessage(AppStrings.unexpectedError);
    _showMessage(
      AppStrings.bought(name),
      action: SnackBarAction(
        label: AppStrings.use,
        onPressed: () => ThemeSettings.use(look),
      ),
    );
  }

  Widget _balance(Wallet wallet) {
    return GlassBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.coinsLabel,
            style: TextStyle(color: context.colors.textSoft),
          ),
          CoinCount(coins: wallet.coins, size: 34),
          const SizedBox(height: 8),
          Text(
            AppStrings.coinsToday(
              wallet.scansOn(DateTime.now()).length,
              dailyScanLimit,
            ),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.coinsHow,
            style: TextStyle(color: context.colors.textSoft, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _button(AppLook look, Wallet wallet) {
    if (!ThemeSettings.canUse(look, wallet)) {
      return FilledButton(
        onPressed: _buying ? null : () => _buy(look, wallet),
        child: Text(AppStrings.coinPrice(look.item.price)),
      );
    }
    final inUse = ThemeSettings.look.value.name == look.name;
    return OutlinedButton(
      onPressed: inUse ? null : () => ThemeSettings.use(look),
      child: Text(inUse ? AppStrings.inUse : AppStrings.use),
    );
  }

  Widget _look(AppLook look, Wallet wallet) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GlassBox(
        child: Row(
          children: [
            LookPreview(look: look),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.lookNames[look.name]!,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppStrings.lookAbouts[look.name]!,
                    style: TextStyle(color: context.colors.textSoft),
                  ),
                  const SizedBox(height: 12),
                  _button(look, wallet),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WalletBuilder(
      failed: const Center(child: Text(AppStrings.unexpectedError)),
      builder: (context, wallet) {
        if (wallet == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _balance(wallet),
            const SizedBox(height: 20),
            Text(
              AppStrings.looksTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            for (final look in appLooks)
              if (!look.free) _look(look, wallet),
            // Yalnızca debug sürümünde görünür.
            if (kDebugMode)
              TextButton.icon(
                icon: const Icon(Icons.science_outlined),
                label: const Text(AppStrings.devAddCoins),
                onPressed: () => WalletStore.instance.addTestCoins(
                  AuthService.instance.currentUser!.id,
                ),
              ),
          ],
        );
      },
    );
  }
}

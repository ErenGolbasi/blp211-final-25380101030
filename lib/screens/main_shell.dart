// Giriş sonrası ana kabuk: üstte başlık ve Çıkış, altta beş sekmeli gezinme çubuğu.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_service.dart';
import '../services/theme_settings.dart';
import '../services/voice_catalog.dart';
import '../services/wallet_store.dart';
import '../widgets/coins.dart';
import '../widgets/night_background.dart';
import '../widgets/theme_switch.dart';
import 'history_tab.dart';
import 'home_tab.dart';
import 'login_screen.dart';
import 'market_tab.dart';
import 'profile_tab.dart';
import 'stats_tab.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0; // Seçili sekme.

  static const _titles = [
    AppStrings.tabHome,
    AppStrings.tabHistory,
    AppStrings.tabMarket,
    AppStrings.tabStats,
    AppStrings.tabProfile,
  ];
  static const _marketIndex = 2;
  static const _statsIndex = 3;

  @override
  void initState() {
    super.initState();
    _checkLook();
  }

  // Telefonda seçili tema, yazı tipi ya da ses başka hesabınsa ücretsiz olana
  // dönülür.
  Future<void> _checkLook() async {
    final userId = AuthService.instance.currentUser?.id;
    if (userId == null) return;
    try {
      final wallet = await WalletStore.instance.loadWallet(userId);
      await ThemeSettings.keepOwned(wallet);
      await keepOwnedVoice(wallet);
    } catch (_) {
      // Cüzdan okunamadı: seçili tema kalır.
    }
  }

  void _openMarket() => setState(() => _index = _marketIndex);

  void _logout() {
    AuthService.instance.logout();
    // Yığındaki bütün sayfalar silinir; geri tuşuyla kabuğa dönülemez.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.logout),
            tooltip: AppStrings.logout,
            onPressed: _logout,
          ),
          // Geniş yazı tipinde başlık kesilmez, küçülür.
          title: FittedBox(fit: BoxFit.scaleDown, child: Text(_titles[_index])),
          actions: [
            if (_index == 0) ...[
              CoinBadge(onTap: _openMarket),
              const Padding(
                padding: EdgeInsets.only(left: 4, right: 12),
                child: ThemeSwitch(),
              ),
            ],
          ],
        ),
        // IndexedStack bütün sekmeleri canlı tutar; Profil işaretleri kaybolmaz.
        body: IndexedStack(
          index: _index,
          children: [
            // active: sekme yeniden açılınca profil seçimleri tazelenir.
            HomeTab(
              active: _index == 0,
              onOpenStats: () => setState(() => _index = _statsIndex),
            ),
            HistoryTab(active: _index == 1),
            MarketTab(active: _index == _marketIndex),
            StatsTab(active: _index == _statsIndex),
            ProfileTab(onOpenMarket: _openMarket),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: AppStrings.tabHome,
            ),
            NavigationDestination(
              icon: Icon(Icons.history),
              label: AppStrings.tabHistory,
            ),
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              label: AppStrings.tabMarket,
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: AppStrings.tabStats,
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: AppStrings.tabProfile,
            ),
          ],
        ),
      ),
    );
  }
}

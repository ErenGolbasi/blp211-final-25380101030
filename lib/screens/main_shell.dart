// Giriş sonrası ana kabuk: üstte başlık ve Çıkış, altta dört sekmeli gezinme çubuğu.

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../services/auth_service.dart';
import '../widgets/night_background.dart';
import '../widgets/theme_switch.dart';
import 'history_tab.dart';
import 'home_tab.dart';
import 'login_screen.dart';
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
    AppStrings.tabStats,
    AppStrings.tabProfile,
  ];
  static const _statsIndex = 2;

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
          title: Text(_titles[_index]),
          actions: [
            if (_index == 0)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: ThemeSwitch(),
              ),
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
            StatsTab(active: _index == _statsIndex),
            const ProfileTab(),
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

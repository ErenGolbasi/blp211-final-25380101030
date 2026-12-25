// Temalar ekranı (Profil'den açılır): alınmış temalar arasında geçiş.
// Alınmayanlar kilitlidir. "Markette gör" seçilirse sayfa true ile kapanır.

import 'package:flutter/material.dart';

import '../app_looks.dart';
import '../app_strings.dart';
import '../app_theme.dart';
import '../models/wallet.dart';
import '../services/theme_settings.dart';
import '../widgets/coins.dart';
import '../widgets/look_preview.dart';
import '../widgets/night_background.dart';
import '../widgets/notice_dialog.dart';

class LooksScreen extends StatelessWidget {
  const LooksScreen({super.key});

  Future<void> _showLocked(BuildContext context, AppLook look) async {
    final goToMarket = await showDialog<bool>(
      context: context,
      builder: (context) => NoticeDialog(
        icon: Icons.lock_outline,
        title: AppStrings.lockedTitle(AppStrings.lookNames[look.name]!),
        messages: [AppStrings.lockedBody(look.item.price)],
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.seeInMarket),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.close),
          ),
        ],
      ),
    );
    if (goToMarket == true && context.mounted) Navigator.of(context).pop(true);
  }

  Widget _card(BuildContext context, AppLook look, Wallet? wallet) {
    final colors = context.colors;
    final open = ThemeSettings.canUse(look, wallet);
    final inUse = ThemeSettings.look.value.name == look.name;
    return Semantics(
      button: true,
      selected: inUse,
      child: InkWell(
        customBorder: context.shape.box,
        onTap: () =>
            open ? ThemeSettings.use(look) : _showLocked(context, look),
        child: Container(
          width: 156,
          padding: const EdgeInsets.all(12),
          decoration: ShapeDecoration(
            color: colors.glass,
            shape: context.shape.boxWith(
              inUse ? colors.accent : colors.border,
              inUse ? 3 : 1,
            ),
          ),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  // Kilitli tema soluk görünür.
                  Opacity(
                    opacity: open ? 1 : .4,
                    child: LookPreview(look: look, height: 150),
                  ),
                  if (!open)
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: colors.card,
                      child: Icon(Icons.lock, color: colors.text),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                AppStrings.lookNames[look.name]!,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                inUse
                    ? AppStrings.inUse
                    : open
                    ? AppStrings.use
                    : AppStrings.locked,
                style: TextStyle(
                  color: inUse ? colors.accent : colors.textSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.looksTitle)),
        body: WalletBuilder(
          // Cüzdan okunamazsa da ücretsiz tema seçilebilir.
          builder: (context, wallet) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                AppStrings.looksNote,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.colors.textSoft),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final look in appLooks) _card(context, look, wallet),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

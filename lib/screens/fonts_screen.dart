// Yazı tipleri ekranı (Profil'den açılır): alınmış yazı tipleri arasında geçiş.
// Alınmayanlar kilitlidir. "Markette gör" seçilirse sayfa true ile kapanır.

import 'package:flutter/material.dart';

import '../app_fonts.dart';
import '../app_strings.dart';
import '../app_theme.dart';
import '../models/wallet.dart';
import '../services/theme_settings.dart';
import '../widgets/coins.dart';
import '../widgets/font_preview.dart';
import '../widgets/locked_dialog.dart';
import '../widgets/night_background.dart';

class FontsScreen extends StatelessWidget {
  const FontsScreen({super.key});

  Future<void> _showLocked(BuildContext context, AppFont font) async {
    final name = AppStrings.fontNames[font.name]!;
    final goToMarket = await showLockedDialog(context, name, font.item);
    if (goToMarket && context.mounted) Navigator.of(context).pop(true);
  }

  Widget _row(BuildContext context, AppFont font, Wallet? wallet) {
    final colors = context.colors;
    final open = ThemeSettings.canUseFont(font, wallet);
    final inUse = ThemeSettings.font.value.name == font.name;
    // Kilitli olan soluk görünür ama okunur kalır.
    final ink = open ? colors.text : colors.textSoft;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        selected: inUse,
        child: Material(
          color: colors.glass,
          shape: context.shape.boxWith(
            inUse ? colors.accent : colors.border,
            inUse ? 3 : 1,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () =>
                open ? ThemeSettings.useFont(font) : _showLocked(context, font),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.fontNames[font.name]!,
                          style: fontStyle(
                            font,
                            size: 20,
                            weight: FontWeight.w700,
                          ).copyWith(color: ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.fontSample,
                          style: fontStyle(font, size: 15).copyWith(color: ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          inUse
                              ? AppStrings.inUse
                              : open
                              ? AppStrings.fontAbouts[font.name]!
                              : '${AppStrings.locked}, '
                                    '${AppStrings.coinPrice(font.item.price)}',
                          style: TextStyle(
                            color: inUse ? colors.accent : colors.textSoft,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    inUse
                        ? Icons.check_circle
                        : open
                        ? Icons.chevron_right
                        : Icons.lock,
                    color: inUse ? colors.accent : colors.textSoft,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NightBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.fontsTitle)),
        body: WalletBuilder(
          // Cüzdan okunamazsa da ücretsiz yazı tipi seçilebilir.
          builder: (context, wallet) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final font in appFonts) _row(context, font, wallet),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NightBackground(
                      child: LicensePage(applicationName: AppStrings.appName),
                    ),
                  ),
                ),
                child: const Text(AppStrings.licenses),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

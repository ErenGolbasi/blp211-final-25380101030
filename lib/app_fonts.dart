// Uygulamanın yazı tipleri (SPEC 1.23). Dosyalar assets/fonts içinde gelir.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models/shop_item.dart';

class AppFont {
  const AppFont({
    required this.name,
    required this.family,
    this.scale = 1,
    this.free = false,
  });

  /// Değişmeyen kısa ad; telefonda ve hesapta bu saklanır.
  final String name;

  /// pubspec.yaml'daki aile adı; null: telefonun kendi yazısı.
  final String? family;

  /// Harfleri küçük çizilen yazı tipini öbürleriyle eşitleyen çarpan.
  final double scale;

  final bool free;

  ShopItem get item => ShopItem(ShopKind.font, name);

  static AppFont byName(String? name) =>
      appFonts.firstWhere((font) => font.name == name, orElse: () => phoneFont);
}

const AppFont phoneFont = AppFont(name: 'telefon', family: null, free: true);

/// Market'teki ve Profil > Yazı tipleri'ndeki sıra.
const List<AppFont> appFonts = [
  phoneFont,
  AppFont(name: 'atkinson', family: 'Atkinson', free: true),
  AppFont(name: 'grandstander', family: 'Grandstander'),
  AppFont(name: 'courier', family: 'Courier', scale: .95),
  AppFont(name: 'pixelify', family: 'Pixelify', scale: 1.05),
  AppFont(name: 'audiowide', family: 'Audiowide', scale: .92),
  AppFont(name: 'lora', family: 'Lora'),
  AppFont(name: 'caveat', family: 'Caveat', scale: 1.25),
];

/// Yazı tiplerinin lisanslarını "Lisanslar" sayfasına ekler.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final font in appFonts) {
      final family = font.family;
      if (family == null) continue;
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString('assets/fonts/${font.name}-OFL.txt'));
    }
  });
}

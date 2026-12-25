// Temanın biçimleri: düğmeler, kutular, büyük tarama düğmesi ve arka planda
// süzülen desen. Renkler app_theme.dart'taki AppColors'tadır.

import 'package:flutter/material.dart';

/// Arka planda ışıkların üstünde hareket eden desen.
enum Motif { none, waves, sun, petals, grid }

class AppShape extends ThemeExtension<AppShape> {
  const AppShape({
    required this.button,
    required this.box,
    required this.inputRadius,
    required this.scan,
    required this.motif,
  });

  /// Düğmeler, filtreler ve alt çubuktaki seçili işaret.
  final OutlinedBorder button;

  /// Liste satırları, kutular ve pencereler.
  final OutlinedBorder box;

  /// Yazı alanının köşesi (yazı alanı yalnız yuvarlak köşe kabul eder).
  final double inputRadius;

  /// Ana sayfadaki büyük tarama düğmesi ve dalga halkaları.
  final OutlinedBorder scan;

  final Motif motif;

  /// Okibi moru: hap düğmeler, yuvarlak tarama düğmesi.
  static const AppShape classic = AppShape(
    button: StadiumBorder(),
    box: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
    ),
    inputRadius: 16,
    scan: CircleBorder(),
    motif: Motif.none,
  );

  /// Okyanus: iri yuvarlak kutular, kenarı dalgalı deniz kabuğu düğme.
  static const AppShape ocean = AppShape(
    button: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(20)),
    ),
    box: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(28)),
    ),
    inputRadius: 24,
    scan: StarBorder(
      points: 12,
      innerRadiusRatio: .9,
      pointRounding: .5,
      valleyRounding: .5,
    ),
    motif: Motif.waves,
  );

  /// Gün batımı: köşesi az yuvarlak düğmeler, yuvarlatılmış kare.
  static const AppShape sunset = AppShape(
    button: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    box: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    inputRadius: 10,
    scan: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(48)),
    ),
    motif: Motif.sun,
  );

  /// Gül: yaprak gibi iki köşesi sivri düğmeler, çiçek biçimli tarama düğmesi.
  static const AppShape rose = AppShape(
    button: RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(27),
        bottomRight: Radius.circular(27),
        topRight: Radius.circular(6),
        bottomLeft: Radius.circular(6),
      ),
    ),
    box: RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(26),
        bottomRight: Radius.circular(26),
        topRight: Radius.circular(8),
        bottomLeft: Radius.circular(8),
      ),
    ),
    inputRadius: 20,
    scan: StarBorder(
      points: 8,
      innerRadiusRatio: .74,
      pointRounding: .85,
    ),
    motif: Motif.petals,
  );

  /// Grafit: kesik köşeler ve altıgen.
  static const AppShape graphite = AppShape(
    button: BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    box: BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    ),
    inputRadius: 4,
    scan: StarBorder.polygon(sides: 6, pointRounding: .1),
    motif: Motif.grid,
  );

  /// Kenar çizgili kutu biçimi.
  OutlinedBorder boxWith(Color border, [double width = 1]) => box.copyWith(
    side: BorderSide(color: border, width: width),
  );

  @override
  AppShape copyWith() => this;

  // Biçimler arasında ara hâl yoktur; geçişin ortasında yenisine dönülür.
  @override
  AppShape lerp(AppShape? other, double t) =>
      other == null || t < .5 ? this : other;
}

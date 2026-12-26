// Uygulamanın renkleri (açık ve koyu) ve Material teması.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_shape.dart';

/// Uygulamanın renkleri: koyu ("Mor Gece") ve açık ("Canlı Bento") takım.
///
/// Ekranlar renkleri `context.colors.text` gibi okur; tema değişince hepsi
/// kendiliğinden yenilenir. ThemeExtension, Flutter'ın temasına kendi
/// renklerimizi eklemenin yoludur.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brightness,
    required this.background,
    required this.card,
    required this.glass,
    required this.bar,
    required this.text,
    required this.textSoft,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.selected,
    required this.safe,
    required this.safeBg,
    required this.caution,
    required this.cautionBg,
    required this.cautionFill,
    required this.danger,
    required this.dangerBg,
    required this.scan,
    required this.lights,
  });

  final Brightness brightness;

  final Color background; // ekran zemini
  final Color card; // pencereler (saydam değil)
  final Color glass; // kutular ve yazı alanları
  final Color bar; // alt sekme çubuğu
  final Color text;
  final Color textSoft;
  final Color border;

  final Color accent; // düğme, seçili öğe
  final Color onAccent; // accent üstündeki yazı
  final Color accentSoft; // hafif mor zemin
  final Color selected; // seçili sekme ve filtre

  // Sonuç renkleri (SPEC 6. madde, renk kuralı): yazı/ikon tonu ve
  // arkasına gelecek zemin.
  final Color safe, safeBg; // yeşil: uygun
  final Color caution, cautionBg; // sarı: dikkat
  final Color cautionFill; // nokta ve çubuklar; yazıdan canlı olabilir
  final Color danger, dangerBg; // kırmızı: uygun değil

  /// Büyük tarama düğmesinin geçişli rengi: parlak, orta, koyu.
  final List<Color> scan;

  /// Zeminde dolaşan ışıkların renkleri (NightBackground).
  final List<Color> lights;

  /// Koyu tema: çok koyu mor zemin, yarı saydam "cam" kutular.
  static const AppColors night = AppColors(
    brightness: Brightness.dark,
    background: Color(0xFF16061E),
    card: Color(0xFF2A1334),
    glass: Color(0x12FFFFFF),
    bar: Color(0xCC1F0B29),
    text: Color(0xFFF6EEFB),
    textSoft: Color(0xFFCDB8D8),
    border: Color(0x2BFFFFFF),
    accent: Color(0xFFC77DFF),
    onAccent: Color(0xFF1F0529),
    accentSoft: Color(0x33C77DFF),
    selected: Color(0xFF5A189A),
    safe: Color(0xFF6EE0A2),
    safeBg: Color(0x296EE0A2),
    caution: Color(0xFFFFC857),
    cautionBg: Color(0x29FFC857),
    cautionFill: Color(0xFFFFC857),
    danger: Color(0xFFFF8793),
    dangerBg: Color(0x29FF8793),
    scan: _purpleScan,
    lights: [
      Color(0xD97B2CBF),
      Color(0x99C2378F),
      Color(0xA64C3BCF),
      Color(0x8C9D4EDD),
    ],
  );

  /// Açık tema: lila zemin, beyaz kutular, koyu ve net sonuç renkleri.
  static const AppColors day = AppColors(
    brightness: Brightness.light,
    background: Color(0xFFEFE5FB),
    card: Color(0xFFFFFFFF),
    glass: Color(0xFFFFFFFF),
    bar: Color(0xFFFFFFFF),
    text: Color(0xFF240046),
    textSoft: Color(0xFF5A3D78),
    border: Color(0x265A189A),
    accent: Color(0xFF7B2CBF),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE3CCF8),
    selected: Color(0xFFE3CCF8),
    safe: Color(0xFF176B40),
    safeBg: Color(0xFFDDF3E6),
    caution: Color(0xFF8C4E00),
    cautionBg: Color(0xFFFFF1D6),
    cautionFill: Color(0xFFD07A00),
    danger: Color(0xFFA81E2E),
    dangerBg: Color(0xFFFDE2E5),
    scan: _purpleScan,
    lights: [
      Color(0x59D9BCF7),
      Color(0xD9F9DFF1),
      Color(0xB3D9E0FC),
      Color(0x59E3CCF8),
    ],
  );

  static const _purpleScan = [
    Color(0xFF9D4EDD),
    Color(0xFF5A189A),
    Color(0xFF390445),
  ];

  @override
  AppColors copyWith() => this; // tek tek renk değiştirmeye gerek yok

  /// Tema değişirken iki takım arasında yumuşak geçiş: t 0'dan 1'e gider.
  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null || t == 0) return this;
    if (t == 1) return other;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      brightness: t < .5 ? brightness : other.brightness,
      background: mix(background, other.background),
      card: mix(card, other.card),
      glass: mix(glass, other.glass),
      bar: mix(bar, other.bar),
      text: mix(text, other.text),
      textSoft: mix(textSoft, other.textSoft),
      border: mix(border, other.border),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      selected: mix(selected, other.selected),
      safe: mix(safe, other.safe),
      safeBg: mix(safeBg, other.safeBg),
      caution: mix(caution, other.caution),
      cautionBg: mix(cautionBg, other.cautionBg),
      cautionFill: mix(cautionFill, other.cautionFill),
      danger: mix(danger, other.danger),
      dangerBg: mix(dangerBg, other.dangerBg),
      scan: [for (var i = 0; i < scan.length; i++) mix(scan[i], other.scan[i])],
      lights: [
        for (var i = 0; i < lights.length; i++) mix(lights[i], other.lights[i]),
      ],
    );
  }
}

/// `context.colors`: o an geçerli renk takımı.
extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.night;

  /// Geçerli temanın düğme, kutu ve arka plan biçimleri.
  AppShape get shape =>
      Theme.of(this).extension<AppShape>() ?? AppShape.classic;
}

/// Uygulamanın genel görünümü. main.dart'ta verilir; böylece her ekran bu
/// ayarları kendiliğinden kullanır.
class AppTheme {
  AppTheme._();

  static ThemeData night() => build(AppColors.night, AppShape.classic);
  static ThemeData day() => build(AppColors.day, AppShape.classic);

  /// [fontFamily] null ise telefonun kendi yazısı kullanılır.
  static ThemeData build(
    AppColors colors,
    AppShape shape, {
    String? fontFamily,
  }) {
    final dark = colors.brightness == Brightness.dark;
    // Material 3, tek bir "tohum" renkten bütün renk ailesini üretir.
    // Ana rolleri kendi paletimizle eziyoruz.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: colors.scan[1],
      brightness: colors.brightness,
      primary: colors.accent,
      onPrimary: colors.onAccent,
      primaryContainer: dark ? colors.selected : colors.accentSoft,
      onPrimaryContainer: colors.text,
      surface: colors.background,
      onSurface: colors.text,
      onSurfaceVariant: colors.textSoft,
      outlineVariant: colors.border,
      error: colors.danger,
    );

    // Düğme yazısı ailesini kendiliğinden almaz, ayrıca verilir.
    final buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(shape.inputRadius),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      extensions: [colors, shape],
      // Ekranların zemini saydam: arkada NightBackground görünür.
      scaffoldBackgroundColor: Colors.transparent,

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        // Telefonun saat ve pil simgeleri zeminin tersi renkte olsun.
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: shape.button,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: shape.button,
          backgroundColor: colors.glass,
          foregroundColor: colors.text,
          side: BorderSide(color: colors.border),
          textStyle: buttonText,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.glass,
        border: inputBorder(colors.border),
        enabledBorder: inputBorder(colors.border),
        focusedBorder: inputBorder(colors.accent, 2),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.bar,
        indicatorColor: colors.selected,
        indicatorShape: shape.button,
        // Harf aralığı yok: geniş yazı tipinde "İstatistik" bölünmesin.
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? colors.text
                : colors.textSoft,
          ),
        ),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.card,
        shape: shape.box,
      ),
      // Bildirim açık temada da koyu mor kalır, zeminden ayrılsın.
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark ? colors.card : colors.scan[2],
        contentTextStyle: TextStyle(
          color: AppColors.night.text,
          fontFamily: fontFamily,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.glass,
        selectedColor: colors.selected, // alt çubuktaki seçili renk
        side: BorderSide(color: colors.border),
        shape: shape.button,
      ),
    );
  }
}

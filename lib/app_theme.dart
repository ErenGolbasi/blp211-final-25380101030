import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Okibi'nin "Mor Gece" renk paleti.
///
/// Zemin çok koyu mor, yazılar açık lila-beyaz. Kutular yarı saydam "cam"
/// görünümünde; arkalarındaki hareketli mor ışıklar hafifçe görünür.
class AppColors {
  AppColors._(); // Bu sınıftan nesne üretilmez, sadece renkleri tutar.

  // Morun tonları.
  static const Color purple = Color(0xFF390445); // kullanıcının koyu moru
  static const Color violet = Color(0xFF7B2CBF);
  static const Color orchid = Color(0xFF9D4EDD);
  static const Color accent = Color(0xFFC77DFF); // düğme, seçili öğe
  static const Color onAccent = Color(0xFF1F0529); // açık morun üstündeki yazı
  static const Color accentSoft = Color(0x33C77DFF); // saydam mor zemin
  static const Color magenta = Color(0xFFC2378F);

  // Zemin, kutular ve yazılar.
  static const Color background = Color(0xFF16061E);
  static const Color card = Color(0xFF2A1334); // pencereler (saydam değil)
  static const Color glass = Color(0x12FFFFFF); // yarı saydam kutu
  static const Color text = Color(0xFFF6EEFB);
  static const Color textSoft = Color(0xFFCDB8D8);
  static const Color border = Color(0x2BFFFFFF);

  // Sonuç renkleri (SPEC 6. madde, renk kuralı): yazı/ikon tonu ve
  // arkasına gelecek saydam zemin.
  static const Color safe = Color(0xFF6EE0A2); // yeşil: uygun
  static const Color safeBg = Color(0x296EE0A2);
  static const Color caution = Color(0xFFFFC857); // sarı: dikkat
  static const Color cautionBg = Color(0x29FFC857);
  static const Color danger = Color(0xFFFF8793); // kırmızı: uygun değil
  static const Color dangerBg = Color(0x29FF8793);
}

/// Uygulamanın genel görünümü. main.dart'ta `theme: AppTheme.night()`
/// olarak verilir; böylece her ekran bu ayarları kendiliğinden kullanır.
class AppTheme {
  AppTheme._();

  static ThemeData night() {
    // Material 3, tek bir "tohum" renkten bütün renk ailesini üretir.
    // Ana rolleri kendi paletimizle eziyoruz.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.violet,
      brightness: Brightness.dark,
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      primaryContainer: AppColors.violet,
      onPrimaryContainer: AppColors.text,
      surface: AppColors.background,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textSoft,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );

    const pill = StadiumBorder();
    const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      colorScheme: colorScheme,
      // Ekranların zemini saydam: arkada NightBackground görünür.
      scaffoldBackgroundColor: Colors.transparent,

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        // Telefonun saat ve pil simgeleri açık renk olsun.
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: pill,
          backgroundColor: AppColors.glass,
          foregroundColor: AppColors.text,
          side: const BorderSide(color: AppColors.border),
          textStyle: buttonText,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.glass,
        border: inputBorder(AppColors.border),
        enabledBorder: inputBorder(AppColors.border),
        focusedBorder: inputBorder(AppColors.accent, 2),
      ),

      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xCC1F0B29),
        indicatorColor: Color(0xFF5A189A),
        elevation: 0,
      ),
      dialogTheme: const DialogThemeData(backgroundColor: AppColors.card),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.card,
        contentTextStyle: TextStyle(color: AppColors.text),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.glass,
        selectedColor: Color(0xFF5A189A), // alt çubuktaki seçili renk
        side: BorderSide(color: AppColors.border),
        shape: pill,
      ),
    );
  }
}

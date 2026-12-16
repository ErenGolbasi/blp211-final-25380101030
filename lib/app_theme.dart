import 'package:flutter/material.dart';

/// Okibi'nin renk paleti.
///
/// Mor yalnızca vurgu rengidir (düğmeler, başlıklar, seçili öğeler).
/// Zemin ve yazılar göz yormayan nötr tonlardadır: saf beyaz yerine
/// kırık beyaz zemin, saf siyah yerine koyu gri-mor yazı.
class AppColors {
  AppColors._(); // Bu sınıftan nesne üretilmez, sadece renkleri tutar.

  // Vurgu: kullanıcının seçtiği koyu mor ve onun çok açık tonu.
  static const Color purple = Color(0xFF390445);
  static const Color purpleLight = Color(0xFFEFE6F2);

  // Nötr tonlar.
  static const Color background = Color(0xFFF8F6F9);
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF2B2530);
  static const Color textSoft = Color(0xFF6B6370);
  static const Color border = Color(0xFFE3DDE6);

  // Sonuç renkleri (SPEC 6. madde, renk kuralı).
  // Her rengin bir yazı/ikon tonu ve onun arkasına gelecek açık zemini var;
  // ikisi birlikte okunaklı ama göze batmayan bir kart oluşturur.
  static const Color safe = Color(0xFF2E7D4F); // yeşil: uygun
  static const Color safeBg = Color(0xFFE6F4EC);
  static const Color caution = Color(0xFF8A5A00); // sarı: dikkat
  static const Color cautionBg = Color(0xFFFFF4DC);
  static const Color danger = Color(0xFFB3261E); // kırmızı: uygun değil
  static const Color dangerBg = Color(0xFFFCE8E6);
}

/// Uygulamanın genel görünümü. main.dart'ta `theme: AppTheme.light()`
/// olarak verilir; böylece her ekran bu ayarları kendiliğinden kullanır.
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    // Material 3, tek bir "tohum" renkten bütün renk ailesini üretir.
    // Biz ana rolleri kendi paletimizle eziyoruz ki mor sadece vurguda kalsın.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      primary: AppColors.purple,
      onPrimary: Colors.white,
      primaryContainer: AppColors.purpleLight,
      onPrimaryContainer: AppColors.purple,
      surface: AppColors.background,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textSoft,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );

    final roundedSmall = BorderRadius.circular(12);

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,

      // Üst şerit zeminle aynı renkte; başlık ve ikonlar mor.
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.purple,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),

      // Kartlar: beyaz, ince kenarlıklı, gölgesiz.
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),

      // Ana düğmeler: mor, tam genişlik, parmakla rahat basılacak yükseklikte.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: roundedSmall),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // Yazı kutuları (kullanıcı adı, şifre): beyaz, seçilince mor kenarlık.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: roundedSmall,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: roundedSmall,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: roundedSmall,
          borderSide: const BorderSide(color: AppColors.purple, width: 2),
        ),
      ),
    );
  }
}

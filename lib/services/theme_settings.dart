// Görünüş ayarı: hangi tema, hangi yazı tipi, açık mı koyu mu? Yalnız telefonda durur, hesaba yazılmaz.
// Testlerde bellekteki sürümü kullanılır.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_fonts.dart';
import '../app_looks.dart';
import '../app_theme.dart';
import '../models/wallet.dart';

/// Seçimin kaydedildiği yer.
abstract class ThemeStore {
  static ThemeStore instance = PhoneThemeStore();

  Future<bool> loadLight();
  Future<void> saveLight(bool light);

  /// Seçilen temanın adı; hiç seçilmediyse null.
  Future<String?> loadLook();
  Future<void> saveLook(String name);

  /// Seçilen yazı tipinin adı; hiç seçilmediyse null.
  Future<String?> loadFont();
  Future<void> saveFont(String name);
}

class PhoneThemeStore implements ThemeStore {
  static const _key = 'light_theme';
  static const _lookKey = 'theme_look';
  static const _fontKey = 'theme_font';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  @override
  Future<bool> loadLight() async => await _preferences.getBool(_key) ?? false;

  @override
  Future<void> saveLight(bool light) => _preferences.setBool(_key, light);

  @override
  Future<String?> loadLook() => _preferences.getString(_lookKey);

  @override
  Future<void> saveLook(String name) => _preferences.setString(_lookKey, name);

  @override
  Future<String?> loadFont() => _preferences.getString(_fontKey);

  @override
  Future<void> saveFont(String name) => _preferences.setString(_fontKey, name);
}

class InMemoryThemeStore implements ThemeStore {
  bool _light = false;
  String? _look;
  String? _font;

  @override
  Future<bool> loadLight() async => _light;

  @override
  Future<void> saveLight(bool light) async => _light = light;

  @override
  Future<String?> loadLook() async => _look;

  @override
  Future<void> saveLook(String name) async => _look = name;

  @override
  Future<String?> loadFont() async => _font;

  @override
  Future<void> saveFont(String name) async => _font = name;
}

/// Uygulamanın o anki teması.
class ThemeSettings {
  ThemeSettings._();

  /// Açık tema seçili mi? MyApp bunu dinler, değişince bütün uygulama yenilenir.
  static final ValueNotifier<bool> light = ValueNotifier(false);

  /// Seçili tema.
  static final ValueNotifier<AppLook> look = ValueNotifier(okibi);

  /// Seçili yazı tipi.
  static final ValueNotifier<AppFont> font = ValueNotifier(phoneFont);

  /// Üçünden biri değişince haber verir.
  static final Listenable changes = Listenable.merge([light, look, font]);

  /// Seçili tema ve yazı tipiyle uygulamanın görünümü.
  static ThemeData theme({required bool light}) => AppTheme.build(
    look.value.colors(light: light),
    look.value.shape,
    fontFamily: font.value.family,
  );

  /// Uygulama açılırken bir kez çağrılır; okunamazsa koyu tema kalır.
  static Future<void> load() async {
    try {
      light.value = await ThemeStore.instance.loadLight();
      look.value = AppLook.byName(await ThemeStore.instance.loadLook());
      font.value = AppFont.byName(await ThemeStore.instance.loadFont());
    } catch (_) {}
  }

  static Future<void> use(AppLook chosen) async {
    look.value = chosen;
    try {
      await ThemeStore.instance.saveLook(chosen.name);
    } catch (_) {
      // Yazılamadı: tema bu açılışta değişir, sonrakinde hatırlanmaz.
    }
  }

  static Future<void> useFont(AppFont chosen) async {
    font.value = chosen;
    try {
      await ThemeStore.instance.saveFont(chosen.name);
    } catch (_) {
      // Yazılamadı: yazı tipi sonraki açılışta hatırlanmaz.
    }
  }

  /// Telefonda seçili olanı bu hesap almadıysa ücretsiz olana döner.
  static Future<void> keepOwned(Wallet wallet) async {
    if (!canUse(look.value, wallet)) await use(okibi);
    if (!canUseFont(font.value, wallet)) await useFont(phoneFont);
  }

  static bool canUse(AppLook look, Wallet? wallet) =>
      look.free || (wallet?.owns(look.item) ?? false);

  static bool canUseFont(AppFont font, Wallet? wallet) =>
      font.free || (wallet?.owns(font.item) ?? false);

  static Future<void> toggle() async {
    light.value = !light.value;
    try {
      await ThemeStore.instance.saveLight(light.value);
    } catch (_) {
      // Yazılamadı: tema bu açılışta değişir, sonrakinde hatırlanmaz.
    }
  }
}

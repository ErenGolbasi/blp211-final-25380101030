// Tema ayarı: hangi tema, açık mı koyu mu? Yalnız telefonda durur, hesaba yazılmaz.
// Testlerde bellekteki sürümü kullanılır.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_looks.dart';
import '../models/wallet.dart';

/// Seçimin kaydedildiği yer.
abstract class ThemeStore {
  static ThemeStore instance = PhoneThemeStore();

  Future<bool> loadLight();
  Future<void> saveLight(bool light);

  /// Seçilen temanın adı; hiç seçilmediyse null.
  Future<String?> loadLook();
  Future<void> saveLook(String name);
}

class PhoneThemeStore implements ThemeStore {
  static const _key = 'light_theme';
  static const _lookKey = 'theme_look';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  @override
  Future<bool> loadLight() async => await _preferences.getBool(_key) ?? false;

  @override
  Future<void> saveLight(bool light) => _preferences.setBool(_key, light);

  @override
  Future<String?> loadLook() => _preferences.getString(_lookKey);

  @override
  Future<void> saveLook(String name) => _preferences.setString(_lookKey, name);
}

class InMemoryThemeStore implements ThemeStore {
  bool _light = false;
  String? _look;

  @override
  Future<bool> loadLight() async => _light;

  @override
  Future<void> saveLight(bool light) async => _light = light;

  @override
  Future<String?> loadLook() async => _look;

  @override
  Future<void> saveLook(String name) async => _look = name;
}

/// Uygulamanın o anki teması.
class ThemeSettings {
  ThemeSettings._();

  /// Açık tema seçili mi? MyApp bunu dinler, değişince bütün uygulama yenilenir.
  static final ValueNotifier<bool> light = ValueNotifier(false);

  /// Seçili tema.
  static final ValueNotifier<AppLook> look = ValueNotifier(okibi);

  /// Uygulama açılırken bir kez çağrılır; okunamazsa koyu tema kalır.
  static Future<void> load() async {
    try {
      light.value = await ThemeStore.instance.loadLight();
      look.value = AppLook.byName(await ThemeStore.instance.loadLook());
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

  /// Telefonda seçili temayı bu hesap almadıysa ücretsiz temaya döner.
  static Future<void> keepOwned(Wallet wallet) async {
    if (!canUse(look.value, wallet)) await use(okibi);
  }

  static bool canUse(AppLook look, Wallet? wallet) =>
      look.free || (wallet?.owns(look.item) ?? false);

  static Future<void> toggle() async {
    light.value = !light.value;
    try {
      await ThemeStore.instance.saveLight(light.value);
    } catch (_) {
      // Yazılamadı: tema bu açılışta değişir, sonrakinde hatırlanmaz.
    }
  }
}

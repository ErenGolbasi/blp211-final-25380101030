// Tema ayarı: açık mı koyu mu? Yalnız telefonda durur, hesaba yazılmaz.
// Testlerde bellekteki sürümü kullanılır.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seçimin kaydedildiği yer.
abstract class ThemeStore {
  static ThemeStore instance = PhoneThemeStore();

  Future<bool> loadLight();
  Future<void> saveLight(bool light);
}

class PhoneThemeStore implements ThemeStore {
  static const _key = 'light_theme';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  @override
  Future<bool> loadLight() async => await _preferences.getBool(_key) ?? false;

  @override
  Future<void> saveLight(bool light) => _preferences.setBool(_key, light);
}

class InMemoryThemeStore implements ThemeStore {
  bool _light = false;

  @override
  Future<bool> loadLight() async => _light;

  @override
  Future<void> saveLight(bool light) async => _light = light;
}

/// Uygulamanın o anki teması.
class ThemeSettings {
  ThemeSettings._();

  /// Açık tema seçili mi? MyApp bunu dinler, değişince bütün uygulama yenilenir.
  static final ValueNotifier<bool> light = ValueNotifier(false);

  /// Uygulama açılırken bir kez çağrılır; okunamazsa koyu tema kalır.
  static Future<void> load() async {
    try {
      light.value = await ThemeStore.instance.loadLight();
    } catch (_) {}
  }

  static Future<void> toggle() async {
    light.value = !light.value;
    try {
      await ThemeStore.instance.saveLight(light.value);
    } catch (_) {
      // Yazılamadı: tema bu açılışta değişir, sonrakinde hatırlanmaz.
    }
  }
}

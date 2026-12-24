// Sesli okuma ayarı: seçilen ses ve otomatik okuma. Yalnız telefonda durur,
// hesaba yazılmaz. Testlerde bellekteki sürümü kullanılır.

import 'package:shared_preferences/shared_preferences.dart';

class SpeechSettings {
  const SpeechSettings({this.voiceId, this.autoRead = false});

  /// Seçilen sesin kimliği; hiç seçilmediyse null (ilk ses kullanılır).
  final String? voiceId;

  /// Yeni sonuçlar kendiliğinden okunsun mu?
  final bool autoRead;

  SpeechSettings copyWith({String? voiceId, bool? autoRead}) => SpeechSettings(
    voiceId: voiceId ?? this.voiceId,
    autoRead: autoRead ?? this.autoRead,
  );
}

abstract class SpeechSettingsStore {
  static SpeechSettingsStore instance = PhoneSpeechSettingsStore();

  Future<SpeechSettings> load();
  Future<void> save(SpeechSettings settings);
}

class PhoneSpeechSettingsStore implements SpeechSettingsStore {
  static const _voice = 'speech_voice';
  static const _auto = 'speech_auto';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  @override
  Future<SpeechSettings> load() async => SpeechSettings(
    voiceId: await _preferences.getString(_voice),
    autoRead: await _preferences.getBool(_auto) ?? false,
  );

  @override
  Future<void> save(SpeechSettings settings) async {
    final voiceId = settings.voiceId;
    if (voiceId != null) await _preferences.setString(_voice, voiceId);
    await _preferences.setBool(_auto, settings.autoRead);
  }
}

class InMemorySpeechSettingsStore implements SpeechSettingsStore {
  SpeechSettings _settings = const SpeechSettings();

  @override
  Future<SpeechSettings> load() async => _settings;

  @override
  Future<void> save(SpeechSettings settings) async => _settings = settings;
}

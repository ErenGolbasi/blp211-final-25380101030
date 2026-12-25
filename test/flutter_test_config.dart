// Bütün testlerden önce çalışır (flutter_test bu dosyayı adından tanır).
import 'dart:async';

import 'package:okibi/services/speech_player.dart';
import 'package:okibi/services/speech_settings.dart';
import 'package:okibi/services/theme_settings.dart';
import 'package:okibi/services/wallet_store.dart';
import 'package:okibi/widgets/motion.dart';

import 'fake_speech.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Durmadan dönen animasyonlar kapalı: yoksa pumpAndSettle hiç bitmez.
  loopingAnimations = false;
  // Testler ses çalmaz, telefon ayarına dokunmaz.
  SpeechPlayer.instance = FakeSpeechPlayer();
  SpeechSettingsStore.instance = InMemorySpeechSettingsStore();
  ThemeStore.instance = InMemoryThemeStore();
  WalletStore.instance = InMemoryWalletStore();
  await testMain();
}

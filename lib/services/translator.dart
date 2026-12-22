// İngilizce → Türkçe çevirmen arayüzü.
// Testlerde `Translator.instance` sahte bir çevirmenle değiştirilir.

import 'mlkit_translator.dart';

abstract class Translator {
  static Translator instance = MlKitTranslator();

  /// Çeviri için gereken dil paketi cihazda hazır mı?
  Future<bool> isReady();

  /// İngilizce metni Türkçeye çevirir. Çeviremezse hata fırlatır.
  Future<String> toTurkish(String english);
}

// İngilizce → Türkçe çevirmen arayüzü.
// Testlerde sahte bir çevirmen kullanılır; gerçeği cihaz içi çeviri yapacak.

abstract class Translator {
  /// Çeviri için gereken dil paketi cihazda hazır mı?
  Future<bool> isReady();

  /// İngilizce metni Türkçeye çevirir. Çeviremezse hata fırlatır.
  Future<String> toTurkish(String english);
}

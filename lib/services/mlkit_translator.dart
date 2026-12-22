// Google ML Kit ile cihaz içi çeviri; metin telefondan dışarı gönderilmez.

import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import 'translator.dart';

class MlKitTranslator implements Translator {
  final OnDeviceTranslatorModelManager _models =
      OnDeviceTranslatorModelManager();

  // İngilizce paketi ML Kit'in içinde gelir; yalnız Türkçe paketi indirilir.
  @override
  Future<bool> isReady() =>
      _models.isModelDownloaded(TranslateLanguage.turkish.bcpCode);

  @override
  Future<String> toTurkish(String english) async {
    // Paket yoksa bir kez indirilir (yaklaşık 30 MB, mobil veride de).
    if (!await isReady()) {
      final downloaded = await _models.downloadModel(
        TranslateLanguage.turkish.bcpCode,
        isWifiRequired: false,
      );
      if (!downloaded) throw Exception('Dil paketi indirilemedi');
    }

    final translator = OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.english,
      targetLanguage: TranslateLanguage.turkish,
    );
    try {
      return await translator.translateText(english);
    } finally {
      // Hata olsa da kaynağı kapat.
      await translator.close();
    }
  }
}

// Sözlük dosyasını (assets/dictionary/tr.json) okuyup Dictionary'ye çevirir.

import 'package:flutter/services.dart' show rootBundle;

import '../models/dictionary.dart';

class DictionaryLoader {
  DictionaryLoader._();

  // Bir kez yüklenir, sonra bellekten verilir.
  static Dictionary? _cached;

  static Future<Dictionary> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final text = await rootBundle.loadString('assets/dictionary/tr.json');
    final dictionary = Dictionary.parse(text);
    _cached = dictionary;
    return dictionary;
  }
}

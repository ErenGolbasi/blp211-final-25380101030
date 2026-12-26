// "Bu metin gerçekten bir içindekiler listesi mi?" sorusunun cevabı.
// Yeşil sonuç ancak liste doğrulanınca verilir. Saf Dart.

import 'turkish_text.dart';

String _fold(String text) => foldTurkish(turkishLower(text));

// Bütün dillerin harfleri kelimeye dahildir ("süß" içinden "su" çıkmaz).
final _wordBreak = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Listedeki kelimelerden kaç FARKLISI metinde tam olarak geçiyor?
int commonWordCount(String text, List<String> wordList) {
  final words = _fold(text).split(_wordBreak).toSet();
  return wordList.map(_fold).toSet().where(words.contains).length;
}

// Besin değerleri tablosunun başladığı yer (harfsiz metinde). Tabloda da
// "yağ, şeker, tuz" yazar; bunlar içindekiler listesinin kanıtı olamaz.
final _nutritionTable = RegExp(
  r'(?<![a-z])(?:kcal|kj)(?![a-z])|enerji\s*[(/:\d]|energy\s*[(/:\d]|'
  r'enerji ve besin|besin (?:oge|deger)|karbonhidrat|carbohydrate|nutrition',
);

/// Metinde besin değerleri tablosu var mı?
bool hasNutritionTable(String text) => _nutritionTable.hasMatch(_fold(text));

/// Listenin kendisi: "İçindekiler" başlığından besin tablosuna kadar.
String withoutNutritionTable(String text) {
  final list = _fold(ingredientsSection(text) ?? text);
  final table = _nutritionTable.firstMatch(list);
  return table == null ? list : list.substring(0, table.start);
}

// Başka bir alfabeyle yazılmış, en az üç harfli kelime (tek "μ" sayılmaz).
final _otherAlphabetWord = RegExp(
  r'(?:(?!\p{Script=Latin})\p{L}){3}',
  unicode: true,
);

// Başka dillerde "şeker, süt, un". Felemenkçe "water", İsveççe "salt" gibi
// kelimeler İngilizceyle aynı olduğu için o metin İngilizce sanılabilir.
const _otherLanguageWords = [
  'suiker', 'melk', 'tarwe', 'zucker', 'milch', 'weizen', 'sucre', 'lait', //
  'farine', 'azúcar', 'leche', 'harina', 'zucchero', 'frumento', 'açúcar',
  'leite', 'socker', 'mjölk', 'sukker', 'mælk', 'zahăr', 'zahar', 'lapte',
  'cukier', 'mleko', 'cukr', 'cukor', 'mlijeko',
];

/// Metinde başka bir dilin izi var mı?
bool hasOtherLanguage(String text) =>
    _otherAlphabetWord.hasMatch(text) ||
    commonWordCount(text, _otherLanguageWords) > 0;

/// Azerbaycanca Türkçeye çok benzer ("su, yağ, unu") ama süt "süd" yazılır.
bool isAzerbaijani(String text) => turkishLower(text).contains('ə');

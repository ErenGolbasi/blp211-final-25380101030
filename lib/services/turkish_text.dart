// Türkçe metin yardımcıları: harf dönüşümü, "İçindekiler" başlığını bulma ve
// kelime benzerliği. Saf Dart.

/// Türkçe küçük harfe çevirir (İ→i, I→ı, sonra toLowerCase).
String turkishLower(String s) {
  return s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
}

/// Türkçe harfleri ASCII karşılıklarına çevirir (ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u).
String foldTurkish(String s) {
  const map = {
    'ç': 'c', 'Ç': 'c', 'ğ': 'g', 'Ğ': 'g', 'ı': 'i', 'İ': 'i', 'I': 'i',
    'ö': 'o', 'Ö': 'o', 'ş': 's', 'Ş': 's', 'ü': 'u', 'Ü': 'u',
  };
  final buffer = StringBuffer();
  for (final ch in s.split('')) {
    buffer.write(map[ch] ?? ch);
  }
  return buffer.toString();
}

// Harf/rakam dizileri (başlık ararken; OCR ilk harfi | ya da ! okuyabilir).
final RegExp _headingWord = RegExp(r'[a-z0-9|!]+');

/// Harfsiz küçük kelime "içindekiler" başlığı mı? Kavisli paketlerde OCR başlığı
/// bozabiliyor ("ondeiler"): "nde" + "i/k" taşıyan, "er" ile biten ve en çok
/// 4 harf farklı kelimeler de başlık sayılır.
bool isIngredientsHeading(String word) {
  // Doğru okunan başlık kelimenin başındadır ("maçindekiler" sayılmaz).
  if (word.contains('cindekil')) {
    return RegExp(r'^[il1|!]?cindekil').hasMatch(word);
  }
  return word.length >= 8 &&
      word.length <= 13 &&
      word.endsWith('er') &&
      RegExp('nde[ik]').hasMatch(word) &&
      !word.startsWith('uzerin') &&
      !word.startsWith('altin') &&
      !word.startsWith('paket') &&
      editDistance(word, 'icindekiler') <= 4;
}

/// İki kelime arasında en az kaç harf ekleme/silme/değiştirme var (Levenshtein).
int editDistance(String a, String b) {
  var previous = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final current = List<int>.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final change = previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final insert = current[j - 1] + 1;
      final delete = previous[j] + 1;
      current[j] = [change, insert, delete].reduce((x, y) => x < y ? x : y);
    }
    previous = current;
  }
  return previous[b.length];
}

/// Metinde "İçindekiler" başlığını arar; bulursa başlıktan sona kadar olan
/// ORİJİNAL metni döndürür, bulamazsa null. Başlık öncesi (marka, barkod) analiz edilmez.
String? ingredientsSection(String text) {
  final folded = foldTurkish(turkishLower(text));
  for (final match in _headingWord.allMatches(folded)) {
    if (!isIngredientsHeading(match[0]!)) continue;
    // Harf dönüşümleri uzunluğu değiştirmediği için konum orijinal metinde de geçerlidir.
    // Değiştirmişse (beklenmez) konumu güvenle taşıyamayız; metnin tamamını veriyoruz.
    if (folded.length != text.length) return text;
    return text.substring(match.start);
  }
  return null;
}

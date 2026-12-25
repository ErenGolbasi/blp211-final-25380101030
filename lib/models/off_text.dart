// Open Food Facts metinlerindeki yazım bozukluklarını düzeltir. Saf Dart.

// Harf + ayrı yazılmış işaret → tek harf. Ekranda aynı görünürler ama
// "peyni̇r" kural motorunda "peyni" ve "r" diye ikiye bölünürdü.
const _joined = {
  'i\u0307': 'i', 'I\u0307': 'İ', //
  'u\u0308': 'ü', 'U\u0308': 'Ü', 'o\u0308': 'ö', 'O\u0308': 'Ö',
  's\u0327': 'ş', 'S\u0327': 'Ş', 'c\u0327': 'ç', 'C\u0327': 'Ç',
  'g\u0306': 'ğ', 'G\u0306': 'Ğ',
};

// Metne karışan HTML işaretleri. "&amp;" önce gelir ("&amp;quot;" için).
const _html = {
  '&amp;': '&', '&quot;': '"', '&lt;': '<', '&gt;': '>', //
  '&apos;': "'", '&#39;': "'", '&nbsp;': ' ',
};

String cleanOffText(String text) {
  var result = text;
  for (final entry in {..._html, ..._joined}.entries) {
    result = result.replaceAll(entry.key, entry.value);
  }
  return result
      // Kalan tek başına işaretler ve görünmeyen karakterler.
      .replaceAll(RegExp('[\u0300-\u036f\u00ad\u200b-\u200f\ufeff]'), '')
      .replaceAll('\u00a0', ' ');
}

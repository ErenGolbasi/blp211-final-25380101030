// Open Food Facts'ten gelen ürün bilgisi (yalnız kullandığımız alanlar).
// Saf Dart; Flutter'a bağlı değil.

class OffProduct {
  const OffProduct._({
    required this.name,
    required this.turkishText,
    required this.englishText,
    required this.hasOtherLanguageOnly,
    required this.allergenTags,
    required this.traceTags,
  });

  /// Ürün adı; yoksa null.
  final String? name;

  /// Türkçe içindekiler metni; yoksa null.
  final String? turkishText;

  /// İngilizce içindekiler metni; yoksa null.
  final String? englishText;

  /// Metin var ama ne Türkçe ne İngilizce.
  final bool hasOtherLanguageOnly;

  /// Alerjen etiketleri, ör. "en:milk".
  final List<String> allergenTags;

  /// "İçerebilir" etiketleri, ör. "en:nuts".
  final List<String> traceTags;

  /// JSON'daki "product" nesnesinden ürünü oluşturur.
  factory OffProduct.fromJson(Map<String, dynamic> product) {
    final language = product['lang'];
    final generalText = _text(product['ingredients_text']);

    // Dile özel alan boşsa, ürünün dili uyuyorsa genel metin kullanılır.
    final turkish = _text(product['ingredients_text_tr']) ??
        (language == 'tr' ? generalText : null);
    final english = _text(product['ingredients_text_en']) ??
        (language == 'en' ? generalText : null);

    return OffProduct._(
      name: _text(product['product_name']),
      turkishText: turkish,
      englishText: english,
      hasOtherLanguageOnly:
          turkish == null && english == null && generalText != null,
      allergenTags: _tags(product['allergens_tags']),
      traceTags: _tags(product['traces_tags']),
    );
  }

  // Yazı değilse ya da yalnız boşluksa null döner.
  static String? _text(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  // Liste değilse boş liste döner; yazı olmayan öğeler atlanır.
  static List<String> _tags(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];
}

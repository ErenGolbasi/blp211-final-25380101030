// Open Food Facts'ten gelen ürün bilgisi (yalnız kullandığımız alanlar).
// Saf Dart; Flutter'a bağlı değil.

import 'off_text.dart';

class OffProduct {
  const OffProduct._({
    required this.name,
    required this.turkishText,
    required this.englishText,
    required this.otherText,
    required this.allergenTags,
    required this.traceTags,
  });

  /// Ürün adı; yoksa ya da Latin harfleriyle yazılmamışsa null.
  final String? name;

  /// Türkçe içindekiler metni; yoksa null.
  final String? turkishText;

  /// İngilizce içindekiler metni; yoksa null.
  final String? englishText;

  /// Türkçe ve İngilizce metin yoksa, başka dilde diye kaydedilmiş metin.
  final String? otherText;

  /// Metin var ama ne Türkçe ne İngilizce diye kaydedilmiş.
  bool get hasOtherLanguageOnly => otherText != null;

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
      name: _readableName(product),
      turkishText: turkish,
      englishText: english,
      otherText: turkish == null && english == null ? generalText : null,
      allergenTags: _tags(product['allergens_tags']),
      traceTags: _tags(product['traces_tags']),
    );
  }

  // Genel ad, kaydı açan gönüllünün dilindedir (ör. Bulgarca "Ети Карам").
  // Bu yüzden önce Türkçe, sonra İngilizce ada, en son genel ada bakılır.
  static String? _readableName(Map<String, dynamic> product) {
    final general = _text(product['product_name']);
    final names = [
      _text(product['product_name_tr']),
      if (product['lang'] == 'tr') general,
      _text(product['product_name_en']),
      general,
    ];
    for (final name in names) {
      if (name == null || _otherAlphabet.hasMatch(name)) continue;
      // "a" ya da yalnız barkod numarası ad değildir.
      if (_letter.allMatches(name).length < 2) continue;
      return name.replaceAll(RegExp(r'\s+'), ' ');
    }
    // Okunabilir ad yok: uygulama kullanıcıya "Ürünün adı ne?" diye sorar.
    return null;
  }

  // Latin alfabesinde olmayan bir harf (Kiril, Arap, Yunan, Çin...).
  // Rakam ve işaretler harf sayılmaz.
  static final _otherAlphabet = RegExp(
    r'(?!\p{Script=Latin})\p{L}',
    unicode: true,
  );

  static final _letter = RegExp(r'\p{L}', unicode: true);

  // Yazı değilse ya da yalnız boşluksa null döner. Bozuk yazım düzeltilir.
  static String? _text(Object? value) {
    if (value is! String) return null;
    final text = cleanOffText(value).trim();
    return text.isEmpty ? null : text;
  }

  // Liste değilse boş liste döner; yazı olmayan öğeler atlanır.
  static List<String> _tags(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];
}

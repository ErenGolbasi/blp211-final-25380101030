// Alerjen/katkı sözlüğünün modelleri. Veri `assets/dictionary/tr.json` dosyasından gelir.

import 'dart:convert';

/// Sözlükteki bir hassasiyetin (ör. gluten) kuralları.
class SensitivityRule {
  const SensitivityRule({
    required this.id,
    required this.description,
    required this.keywords,
    required this.eCodes,
    required this.suspicious,
    required this.exceptions,
    this.english = const {},
    this.englishSuspicious = const {},
    this.englishExceptions = const [],
    this.freeWords = const [],
    this.freeSignals = const [],
    this.coreWords = const [],
    this.strictShortWords = false,
  });

  /// Kararlı kimlik (AppStrings.sensitivities ile aynı), ör. "gluten".
  final String id;

  /// Bulgu cümlesinde kullanılan kısa açıklama, ör. "gluten içerir".
  final String description;

  /// Kesin eşleşme kelimeleri/ifadeleri (kelime başı eşleşir).
  final List<String> keywords;

  /// Kesin E kodları, "e471" biçiminde.
  final List<String> eCodes;

  /// Kaynağı belirsiz maddeler (sarı uyarı).
  final List<String> suspicious;

  /// Bu kelimelerle başlayan metin kelimeleri eşleşme sayılmaz.
  final List<String> exceptions;

  /// İngilizce adlar → Türkçe karşılığı. Tam kelime eşleşir (kelime başı değil).
  final Map<String, String> english;

  /// Kaynağı belirsiz İngilizce adlar → Türkçe karşılığı (sarı uyarı).
  final Map<String, String> englishSuspicious;

  /// Alerjen sayılmayan İngilizce ifadeler, ör. "coconut milk".
  final List<String> englishExceptions;

  /// Yanındaki maddeyi temize çıkaran kelime: "laktozsuz süt".
  final List<String> freeWords;

  /// Ürünün bütününün arındırıldığını gösteren kelime: "laktaz" (enzim).
  final List<String> freeSignals;

  /// Arındırma ibaresinin temize çıkaramadığı asıl madde: "laktoz".
  final List<String> coreWords;

  /// true: 4 harfe kadar olan kelimeler yalnız bilinen eklerle eşleşir
  /// ("bal", "balık"ı yakalamaz). Kullanıcının yazdığı maddelerde kullanılır.
  final bool strictShortWords;

  factory SensitivityRule.fromJson(Map<String, dynamic> json) {
    return SensitivityRule(
      id: json['id'] as String,
      description: json['description'] as String,
      keywords: _stringList(json['keywords']),
      eCodes: _stringList(json['eCodes']),
      suspicious: _stringList(json['suspicious']),
      exceptions: _stringList(json['exceptions']),
      english: _stringMap(json['english']),
      englishSuspicious: _stringMap(json['englishSuspicious']),
      englishExceptions: _stringList(json['englishExceptions']),
      freeWords: _stringList(json['freeWords']),
      freeSignals: _stringList(json['freeSignals']),
      coreWords: _stringList(json['coreWords']),
    );
  }
}

/// Tüm sözlük: dile özgü sözcük listeleri ve hassasiyet kuralları.
class Dictionary {
  const Dictionary({
    required this.language,
    required this.ingredientsMarker,
    required this.traceWords,
    required this.negationWords,
    required this.noClaimNegations,
    required this.negationSuffixes,
    required this.linkWords,
    required this.fillerWords,
    required this.claimNouns,
    required this.sensitivities,
    this.englishNegations = const [],
    this.englishNouns = const {},
    this.englishFillers = const {},
    this.ocrLookalikes = const [],
    this.commonIngredients = const [],
    this.englishCommonIngredients = const [],
  });

  final String language;

  /// "İçindekiler" sözcüğünün küçük harfli hâli.
  final String ingredientsMarker;

  /// "içerebilir / eser miktar" gibi iz uyarısı sözcükleri.
  final List<String> traceWords;

  /// Olumsuzluk bildiren tam kelime ya da ifadeler ("içermez", "ihtiva etmez").
  final List<String> negationWords;

  /// Olumsuzlayan ama beyan sayılmayan kelimeler ("içermeyen tesis").
  final List<String> noClaimNegations;

  /// Olumsuzluk ekleri ("siz", "sız", "suz", "süz").
  final List<String> negationSuffixes;

  /// "içermez"e bağlayan tam kelimeler ("kaynaklı", "türevi").
  final List<String> linkWords;

  /// Üzerinden geçilen ama bağ kurmayan tam kelimeler ("hiçbir", "şekilde").
  final List<String> fillerWords;

  /// Beyanlarda geçen genel adlar ("koruyucu", "katkı", "bileşen"); kelime başı eşleşir.
  final List<String> claimNouns;

  final List<SensitivityRule> sensitivities;

  /// "does not contain" gibi İngilizce olumsuzluk ifadeleri.
  final List<String> englishNegations;

  /// Beyanda geçen İngilizce genel adlar → Türkçesi ("preservative": "koruyucu").
  final Map<String, String> englishNouns;

  /// Beyanda araya giren İngilizce sözcükler → Türkçesi (çoğu boş).
  final Map<String, String> englishFillers;

  /// Alerjene bir harf benzeyen ama alerjen olmayan kelimeler ("kafein" ≠ "kazein").
  final List<String> ocrLookalikes;

  /// Gerçek bir Türkçe içindekiler listesinde geçen sık kelimeler (tam kelime).
  final List<String> commonIngredients;

  /// Aynısının İngilizcesi.
  final List<String> englishCommonIngredients;

  /// Kullanıcının kendi maddeleri eklenmiş kopya.
  Dictionary withRules(List<SensitivityRule> rules) => Dictionary(
    language: language,
    ingredientsMarker: ingredientsMarker,
    traceWords: traceWords,
    negationWords: negationWords,
    noClaimNegations: noClaimNegations,
    negationSuffixes: negationSuffixes,
    linkWords: linkWords,
    fillerWords: fillerWords,
    claimNouns: claimNouns,
    sensitivities: [...sensitivities, ...rules],
    englishNegations: englishNegations,
    englishNouns: englishNouns,
    englishFillers: englishFillers,
    ocrLookalikes: ocrLookalikes,
    commonIngredients: commonIngredients,
    englishCommonIngredients: englishCommonIngredients,
  );

  factory Dictionary.fromJson(Map<String, dynamic> json) {
    final rules = (json['sensitivities'] as List)
        .map((e) => SensitivityRule.fromJson(e as Map<String, dynamic>))
        .toList();
    return Dictionary(
      language: json['language'] as String,
      ingredientsMarker: json['ingredientsMarker'] as String,
      traceWords: _stringList(json['traceWords']),
      englishNegations: _stringList(json['englishNegations']),
      englishNouns: _stringMap(json['englishNouns']),
      englishFillers: _stringMap(json['englishFillers']),
      ocrLookalikes: _stringList(json['ocrLookalikes']),
      commonIngredients: _stringList(json['commonIngredients']),
      englishCommonIngredients: _stringList(json['englishCommonIngredients']),
      negationWords: _stringList(json['negationWords']),
      noClaimNegations: _stringList(json['noClaimNegations']),
      negationSuffixes: _stringList(json['negationSuffixes']),
      linkWords: _stringList(json['linkWords']),
      fillerWords: _stringList(json['fillerWords']),
      claimNouns: _stringList(json['claimNouns']),
      sensitivities: rules,
    );
  }

  /// JSON metninden sözlük üretir.
  factory Dictionary.parse(String jsonText) {
    return Dictionary.fromJson(jsonDecode(jsonText) as Map<String, dynamic>);
  }
}

/// JSON'daki listeyi `List<String>`'e çevirir; alan yoksa boş liste verir.
List<String> _stringList(Object? value) {
  if (value == null) return const [];
  return (value as List).map((e) => e as String).toList();
}

Map<String, String> _stringMap(Object? value) =>
    (value as Map<String, dynamic>?)?.cast<String, String>() ?? const {};

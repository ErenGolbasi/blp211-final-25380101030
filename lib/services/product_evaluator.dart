// Open Food Facts ürününü değerlendirir: Türkçe ve İngilizce metin, İngilizcenin
// çevirisi ve alerjen etiketleri birlikte tek bir sonuç verir.

import '../app_strings.dart';
import '../models/analysis.dart';
import '../models/off_product.dart';
import '../models/result_status.dart';
import 'analyzer.dart';
import 'ingredient_check.dart';
import 'translator.dart';

// Open Food Facts alerjen etiketi → Okibi hassasiyet kimlikleri.
const Map<String, List<String>> _tagSensitivities = {
  'en:gluten': ['gluten'],
  'en:milk': ['milk', 'lactose_intolerance', 'vegan'],
  'en:eggs': ['egg', 'vegan'],
  'en:peanuts': ['peanut'],
  'en:nuts': ['tree_nuts'],
  'en:soybeans': ['soy'],
  'en:sesame-seeds': ['sesame'],
  'en:fish': ['fish', 'vegan', 'vegetarian'],
  'en:crustaceans': ['crustaceans', 'vegan', 'vegetarian'],
  'en:molluscs': ['molluscs', 'vegan', 'vegetarian'],
  'en:mustard': ['mustard'],
  'en:celery': ['celery'],
  'en:lupin': ['lupin'],
  'en:sulphur-dioxide-and-sulphites': ['sulfite'],
};

// Okibi'de karşılığı olmadığı bilinen etiketler; uyarı gerektirmez.
const Set<String> _ignoredTags = {'en:none'};

/// Bir ürünün değerlendirme sonucu.
class ProductEvaluation {
  const ProductEvaluation({
    required this.result,
    required this.usedTranslation,
    required this.translationFailed,
    required this.otherLanguageOnly,
    required this.hasText,
    required this.unverifiedText,
    required this.unknownAllergen,
  });

  /// Bütün kontrollerin birleşik sonucu.
  final AnalysisResult result;

  /// Çeviri sonuca katıldı mı? (Çeviri notu gösterilir.)
  final bool usedTranslation;

  /// İngilizce metin vardı ama çevrilemedi mi?
  final bool translationFailed;

  /// Ürün metni yalnız başka bir dilde mi?
  final bool otherLanguageOnly;

  /// Okuyabildiğimiz (Türkçe ya da İngilizce) bir metin var mı?
  final bool hasText;

  /// Metin var ama gerçek bir içindekiler listesi olduğu doğrulanamadı mı?
  final bool unverifiedText;

  /// Open Food Facts'te tanımadığımız bir alerjen etiketi var mı?
  final bool unknownAllergen;
}

class ProductEvaluator {
  ProductEvaluator(this.analyzer, this.translator);

  final Analyzer analyzer;
  final Translator translator;

  /// Ne metin ne alerjen etiketi varsa null döner (ürün değerlendirilemez).
  Future<ProductEvaluation?> evaluate(
    OffProduct product,
    Set<String> selectedIds,
  ) async {
    final (:turkish, :english) = _sortByLanguage(product);
    final hasText = turkish.isNotEmpty || english != null;
    if (!hasText &&
        !product.hasOtherLanguageOnly &&
        product.allergenTags.isEmpty &&
        product.traceTags.isEmpty) {
      return null;
    }

    // Her metin ayrı ayrı analiz edilir: Türkçe, İngilizce, çeviri.
    final analyses = <AnalysisResult>[];
    AnalysisResult analyze(String text) {
      final analysis = analyzer.analyze('İçindekiler: $text', selectedIds);
      analyses.add(analysis);
      return analysis;
    }

    // Etiketin kendi metinlerinin analizleri (çeviri burada yer almaz).
    final originals = <AnalysisResult>[];
    for (final text in turkish) {
      originals.add(analyze(text));
    }

    var usedTranslation = false;
    var translationFailed = false;
    if (english != null) {
      originals.add(analyze(english));
      try {
        // Dil paketi indirme dahil en fazla 60 saniye; süre dolarsa hata olur.
        final translated = await translator
            .toTurkish(english)
            .timeout(const Duration(seconds: 60));
        // Okunamayan (boş, "n/a") çeviri hiçbir şeyi kontrol etmez: hata sayılır.
        // Bulduğu bir madde varsa yine de sonuca eklenir ve çeviri notu çıkar.
        final analysis = analyze(translated);
        translationFailed = analysis.unreadable;
        usedTranslation = !analysis.unreadable || analysis.findings.isNotEmpty;
      } catch (_) {
        translationFailed = true;
      }
    }

    // Laktozsuz sütte de "süt" alerjen etiketi bulunur; metin laktozsuz
    // diyorsa laktoz için etikete değil metne bakılır.
    const lactose = 'lactose_intolerance';
    final lactoseFree = [
      ...turkish,
      ?english,
    ].any((text) => analyzer.saysFree(text, lactose));
    final tagIds = lactoseFree
        ? selectedIds.difference(const {lactose})
        : selectedIds;

    // Aynı madde etikette kesin olarak geçiyorsa "iz" etiketi ayrıca yazılmaz.
    final definiteTags = _tagFindings(
      product.allergenTags,
      FindingKind.definite,
      tagIds,
    );
    final definiteIds = {for (final f in definiteTags) f.sensitivityId};
    final traceTags = _tagFindings(
      product.traceTags,
      FindingKind.trace,
      tagIds,
    ).where((f) => !definiteIds.contains(f.sensitivityId));

    // Bulgular ve beyanlar birleştirilir; küme aynı olanı ikinci kez eklemez,
    // ekleme sırasını da korur.
    final findings = <Finding>{
      for (final a in analyses) ...a.findings,
      ...definiteTags,
      ...traceTags,
    }.toList();
    final freeClaims = _freeClaims(originals, findings, selectedIds);

    // En az bir metin analiz edildi ve hiçbiri okunamadı.
    final unreadable =
        analyses.isNotEmpty && analyses.every((a) => a.unreadable);

    final dictionary = analyzer.dictionary;
    final unverifiedText =
        hasText &&
        !turkish.any((t) => _isList(t, dictionary.commonIngredients)) &&
        !(english != null &&
            _isList(english, dictionary.englishCommonIngredients));
    final allIds = {
      for (final s in dictionary.sensitivities) s.id,
      ...selectedIds, // kullanıcının kendi maddeleri
    };
    final unknownAllergen = [
      ...product.allergenTags,
      ...product.traceTags,
    ].expand(_tagParts).any((part) => _readTag(part, allIds).isEmpty);

    // Yeşil yalnız Türkçe/İngilizce metin doğrulandıysa verilir.
    final ResultStatus status;
    if (findings.any((f) => f.kind == FindingKind.definite)) {
      status = ResultStatus.danger;
    } else if (findings.isNotEmpty ||
        !hasText ||
        translationFailed ||
        unreadable ||
        unverifiedText ||
        unknownAllergen) {
      status = ResultStatus.caution;
    } else {
      status = ResultStatus.safe;
    }

    return ProductEvaluation(
      result: AnalysisResult(
        status: status,
        findings: findings,
        unreadable: unreadable,
        noSensitivitiesSelected: selectedIds.isEmpty && !unreadable,
        freeClaims: freeClaims,
      ),
      usedTranslation: usedTranslation,
      translationFailed: translationFailed,
      otherLanguageOnly: product.hasOtherLanguageOnly && !hasText,
      hasText: hasText,
      unverifiedText: unverifiedText,
      unknownAllergen: unknownAllergen,
    );
  }

  // Gönüllüler metni bazen yanlış dile kaydeder (telefonu Fransızca olan biri
  // Türkçe etiketi "Fransızca" diye girer). Dile alan adından değil, metindeki
  // sık içindekiler kelimelerinden karar verilir.
  ({List<String> turkish, String? english}) _sortByLanguage(OffProduct p) {
    final dictionary = analyzer.dictionary;
    int turkishWords(String t) =>
        commonWordCount(t, dictionary.commonIngredients);
    int englishWords(String t) =>
        commonWordCount(t, dictionary.englishCommonIngredients);

    final turkish = <String>[?p.turkishText];
    var english = p.englishText;
    if (english != null &&
        turkishWords(english) >= 2 &&
        turkishWords(english) > englishWords(english)) {
      // "İngilizce" alanında Türkçe metin: çevrilmez, doğrudan okunur.
      // Tek kelime yetmez: adres yazısında da "tuz" geçebilir.
      if (!turkish.contains(english)) turkish.add(english);
      english = null;
    }
    // Başka dilde diye kaydedilmiş metin için daha çok kanıt istenir.
    final other = p.otherText;
    if (other != null) {
      if (turkishWords(other) >= 3) {
        turkish.add(other);
      } else if (englishWords(other) >= 3) {
        english = other;
      }
    }
    return (turkish: turkish, english: english);
  }

  // Metin gerçek bir içindekiler listesi mi? Besin tablosu ya da başka bir dil
  // karışmışsa tek bir "tuz" ya da "water" yetmez, daha çok kelime aranır.
  bool _isList(String text, List<String> commonWords) {
    if (isAzerbaijani(text)) return false;
    final count = commonWordCount(withoutNutritionTable(text), commonWords);
    if (hasOtherLanguage(text)) return count >= 3;
    if (hasNutritionTable(text)) return count >= 2;
    return count >= 1;
  }

  // Etiketin "içermez" beyanları. Sonuçtaki kesin ya da iz bulgusuyla aynı
  // hassasiyete ait beyan listelenmez.
  List<String> _freeClaims(
    List<AnalysisResult> originals,
    List<Finding> findings,
    Set<String> selectedIds,
  ) {
    final foundIds = {
      for (final f in findings)
        if (f.kind != FindingKind.suspicious) f.sensitivityId,
    };
    final allIds = {
      for (final s in analyzer.dictionary.sensitivities) s.id,
      ...selectedIds, // kullanıcının kendi maddeleri
    };
    final claims = <String>{for (final a in originals) ...a.freeClaims};
    return claims.where((claim) {
      final claimed = analyzer.analyze('İçindekiler: $claim', allIds).findings;
      return !claimed.any((f) => foundIds.contains(f.sensitivityId));
    }).toList();
  }

  // Etiketlerin seçili hassasiyetlere düşen bulguları.
  // [kind] "iz" ise hepsi iz sayılır.
  List<Finding> _tagFindings(
    List<String> tags,
    FindingKind kind,
    Set<String> selectedIds,
  ) => {
    for (final part in tags.expand(_tagParts))
      for (final found in _readTag(part, selectedIds).entries)
        Finding(
          found.key,
          kind == FindingKind.trace ? kind : found.value,
          AppStrings.offTagSource,
        ),
  }.toList();

  // Bilinmeyen etiket ("tr:süt ürünü, badem") parçalarına ayrılır; dil kodu,
  // virgül ve bozuk kayıtlardaki görünmez karakterler atılır.
  static final _tagBreak = RegExp(r'[\x00-\x1f,;]+|\b[a-z]{2}:');

  List<String> _tagParts(String tag) {
    if (_ignoredTags.contains(tag)) return const [];
    if (_tagSensitivities.containsKey(tag)) return [tag];
    final parts = [
      for (final part in tag.split(_tagBreak))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    // Hiç parça çıkmazsa etiket tanınmamış sayılır, sessizce atlanmaz.
    return parts.isEmpty ? [tag] : parts;
  }

  // Etiketin [ids] içinden düştüğü hassasiyetler. Standart etiketler tablodan,
  // Türkçe ya da serbest yazılanlar kural motorundan okunur.
  Map<String, FindingKind> _readTag(String part, Set<String> ids) {
    final standard = _tagSensitivities[part];
    if (standard != null) {
      return {
        for (final id in standard)
          if (ids.contains(id)) id: FindingKind.definite,
      };
    }
    final found = <String, FindingKind>{};
    for (final f in analyzer.analyze('İçindekiler: $part', ids).findings) {
      // Aynı maddeye hem kesin hem şüpheli bulgu düşerse kesin olan kalır.
      if (found[f.sensitivityId] != FindingKind.definite) {
        found[f.sensitivityId] = f.kind;
      }
    }
    return found;
  }
}

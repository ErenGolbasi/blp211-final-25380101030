// Open Food Facts ürününü değerlendirir: Türkçe ve İngilizce metin, İngilizcenin
// çevirisi ve alerjen etiketleri birlikte tek bir sonuç verir.

import '../app_strings.dart';
import '../models/analysis.dart';
import '../models/off_product.dart';
import '../models/result_status.dart';
import 'analyzer.dart';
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
    final turkish = product.turkishText;
    final english = product.englishText;
    if (turkish == null &&
        english == null &&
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
    if (turkish != null) originals.add(analyze(turkish));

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
      ?turkish,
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
    final hasText = turkish != null || english != null;

    final dictionary = analyzer.dictionary;
    final unverifiedText =
        hasText &&
        !hasAnyWord(turkish ?? '', dictionary.commonIngredients) &&
        !hasAnyWord(english ?? '', dictionary.englishCommonIngredients);
    final unknownAllergen = [...product.allergenTags, ...product.traceTags].any(
      (tag) =>
          !_tagSensitivities.containsKey(tag) && !_ignoredTags.contains(tag),
    );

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
      otherLanguageOnly: product.hasOtherLanguageOnly,
      unverifiedText: unverifiedText,
      unknownAllergen: unknownAllergen,
    );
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
  List<Finding> _tagFindings(
    List<String> tags,
    FindingKind kind,
    Set<String> selectedIds,
  ) => [
    for (final tag in tags)
      for (final id in _tagSensitivities[tag] ?? const <String>[])
        if (selectedIds.contains(id))
          Finding(id, kind, AppStrings.offTagSource),
  ];
}

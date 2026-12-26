// Aynı etiketin birden çok OCR okumasını tek sonuca birleştirir. Kavisli paketlerde
// her okuma başka harfleri kaçırdığı için birinde görülen alerjen sonuca girer.

import '../models/analysis.dart';
import '../models/result_status.dart';
import 'analyzer.dart';
import 'turkish_text.dart';
import 'ingredient_check.dart';

/// Hiçbir okumada "İçindekiler" bölümü yoksa null.
AnalysisResult? analyzeReadings(
  Analyzer analyzer,
  List<String> texts,
  Set<String> selectedIds,
) {
  // Başlığı okunan karelerin bölümleri ve başlığı okunamayan kareler.
  final sections = <String>[];
  final headless = <String>[];
  for (final text in texts) {
    final section = ingredientsSection(text);
    if (section == null) {
      headless.add(text);
    } else {
      sections.add(section);
    }
  }
  if (sections.isEmpty) return null;

  final results = [
    for (final section in sections)
      analyzer.analyze(section, selectedIds, fuzzy: true),
  ];
  // Başlıksız karede görülen madde kaybolmaz; listede olduğu kesin olmadığı
  // için "net okunamadı" (sarı) sayılır. Bu karelerden beyan alınmaz.
  final headlessFindings = [
    for (final text in headless)
      [
        for (final f
            in analyzer.analyze(text, selectedIds, fuzzy: true).findings)
          if (f.kind == FindingKind.definite || f.kind == FindingKind.trace)
            Finding(f.sensitivityId, FindingKind.unclear, f.matchedText),
      ],
  ];

  final findings = _mergeFindings([
    for (final result in results) result.findings,
    ...headlessFindings,
  ]);
  // Bir okumada net görülen madde için "net okunamadı" satırı gereksizdir.
  final definiteIds = {
    for (final f in findings)
      if (f.kind == FindingKind.definite) f.sensitivityId,
  };
  findings.removeWhere(
    (f) =>
        f.kind == FindingKind.unclear && definiteIds.contains(f.sensitivityId),
  );

  // Bulunan bir maddeyle çelişen "içermez" beyanı listelenmez.
  final foundIds = {
    ...definiteIds,
    for (final list in headlessFindings)
      for (final f in list) f.sensitivityId,
  };
  final allIds = {
    for (final r in analyzer.dictionary.sensitivities) r.id,
    ...selectedIds, // kullanıcının kendi maddeleri
  };
  final claims = <String>[];
  for (final claim in results.expand((r) => r.freeClaims)) {
    final about = analyzer.analyze('İçindekiler: $claim', allIds).findings;
    if (about.any((f) => foundIds.contains(f.sensitivityId))) continue;
    if (!claims.contains(claim)) claims.add(claim);
  }

  final unreadable = results.every((r) => r.unreadable);
  // Yeşil için olumlu kanıt: bölümlerden birinde sık bir içindekiler kelimesi.
  // Besin değerleri tablosundaki "yağ, tuz, şeker" kanıt sayılmaz.
  final common = analyzer.dictionary.commonIngredients;
  final unverified = !sections.any(
    (s) => commonWordCount(withoutNutritionTable(s), common) > 0,
  );
  final ResultStatus status;
  if (definiteIds.isNotEmpty) {
    status = ResultStatus.danger;
  } else if (findings.isNotEmpty || unreadable || unverified) {
    status = ResultStatus.caution;
  } else {
    status = ResultStatus.safe;
  }
  return AnalysisResult(
    status: status,
    findings: findings,
    unreadable: unreadable,
    noSensitivitiesSelected: selectedIds.isEmpty && !unreadable,
    freeClaims: claims,
    unverified: unverified,
  );
}

/// Bütün okumaların farklı bulguları. Biri diğerinin içinde geçiyorsa (aynı
/// hassasiyet ve tür: "buğday", "buğday unu") yalnız uzun olan kalır.
List<Finding> _mergeFindings(List<List<Finding>> readings) {
  // Küme aynı bulguyu ikinci kez eklemez, ekleme sırasını da korur.
  final all = <Finding>{for (final reading in readings) ...reading};

  bool isPartOf(Finding short, Finding long) =>
      short != long &&
      short.sensitivityId == long.sensitivityId &&
      short.kind == long.kind &&
      long.matchedText.contains(short.matchedText) &&
      // İkisini yan yana gören okuma varsa ayrı maddelerdir ("bal", "balık").
      !readings.any((r) => r.contains(short) && r.contains(long));

  return [
    for (final finding in all)
      if (!all.any((other) => isPartOf(finding, other))) finding,
  ];
}

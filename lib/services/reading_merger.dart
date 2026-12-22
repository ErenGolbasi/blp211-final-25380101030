// Aynı etiketin birden çok OCR okumasını tek sonuca birleştirir. Kavisli paketlerde
// her okuma başka harfleri kaçırdığı için birinde görülen alerjen sonuca girer.

import '../models/analysis.dart';
import '../models/result_status.dart';
import 'analyzer.dart';

/// Hiçbir okumada "İçindekiler" bölümü yoksa null.
AnalysisResult? analyzeReadings(
  Analyzer analyzer,
  List<String> texts,
  Set<String> selectedIds,
) {
  final results = [
    for (final text in texts)
      if (ingredientsSection(text) case final section?)
        analyzer.analyze(section, selectedIds, fuzzy: true),
  ];
  if (results.isEmpty) return null;

  // Aynı hassasiyet ve türden tek satır yeter.
  final findings = <Finding>[];
  for (final result in results) {
    for (final finding in result.findings) {
      final seen = findings.any(
        (f) =>
            f.sensitivityId == finding.sensitivityId && f.kind == finding.kind,
      );
      if (!seen) findings.add(finding);
    }
  }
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
  final allIds = {for (final r in analyzer.dictionary.sensitivities) r.id};
  final claims = <String>[];
  for (final claim in results.expand((r) => r.freeClaims)) {
    final about = analyzer.analyze('İçindekiler: $claim', allIds).findings;
    if (about.any((f) => definiteIds.contains(f.sensitivityId))) continue;
    if (!claims.contains(claim)) claims.add(claim);
  }

  final unreadable = results.every((r) => r.unreadable);
  final ResultStatus status;
  if (definiteIds.isNotEmpty) {
    status = ResultStatus.danger;
  } else if (findings.isNotEmpty || unreadable) {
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
  );
}

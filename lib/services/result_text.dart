// Sonuç metinleri: analiz sonucundan ekranda görünecek satırları üretir.

import '../app_strings.dart';
import '../models/analysis.dart';
import '../models/dictionary.dart';
import '../models/result_status.dart';

/// Sonucun "neden" satırları: önce okunamadı uyarısı, sonra her bulgu.
List<String> reasonLines(AnalysisResult result, Dictionary dictionary) {
  // Kuralın açıklaması kimlikle bulunur.
  final descriptions = {
    for (final rule in dictionary.sensitivities) rule.id: rule.description,
  };
  final lines = <String>[];
  if (result.unreadable) lines.add(AppStrings.unreadableText);
  for (final f in result.findings) {
    lines.add(
      AppStrings.describeFinding(f, descriptions[f.sensitivityId] ?? ''),
    );
  }
  if (result.findings.isEmpty && result.noSensitivitiesSelected) {
    lines.add(AppStrings.noSensitivitiesSelected);
  }
  return lines;
}

/// Duruma göre kartın başlığı.
String statusTitle(ResultStatus status) {
  switch (status) {
    case ResultStatus.safe:
      return AppStrings.resultSafe;
    case ResultStatus.caution:
      return AppStrings.resultCaution;
    case ResultStatus.danger:
      return AppStrings.resultDanger;
  }
}

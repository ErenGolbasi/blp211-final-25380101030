// Sonuç metinleri: analiz sonucundan ekranda görünecek satırları üretir.

import '../app_strings.dart';
import '../models/analysis.dart';
import '../models/dictionary.dart';
import '../models/result_status.dart';
import 'own_items.dart';

/// Sonucun "neden" satırları: önce okuma uyarıları, sonra her bulgu.
List<String> reasonLines(AnalysisResult result, Dictionary dictionary) {
  // Kuralın açıklaması kimlikle bulunur.
  final descriptions = {
    for (final rule in dictionary.sensitivities) rule.id: rule.description,
  };
  final lines = <String>[];
  if (result.unreadable) lines.add(AppStrings.unreadableText);
  if (result.unverified) lines.add(AppStrings.unverifiedLabelLine);
  for (final f in result.findings) {
    lines.add(
      AppStrings.describeFinding(
        f,
        _description(f.sensitivityId, descriptions),
      ),
    );
  }
  if (result.findings.isEmpty && result.noSensitivitiesSelected) {
    lines.add(AppStrings.noSensitivitiesSelected);
  }
  return lines;
}

String _description(String id, Map<String, String> descriptions) =>
    descriptions[id] ?? (isOwnItem(id) ? ownItemRule(id).description : '');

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

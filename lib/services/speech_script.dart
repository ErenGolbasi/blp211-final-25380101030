// Sesli okuma: sonuçtan hangi hazır cümlelerin okunacağını seçer (SPEC 1.18).
// Cümle yerine kimliği döner, ör. 'found.gluten'; metni ve sesi ses paketindedir.
// Saf Dart; Flutter'a bağlı değil.

import '../models/analysis.dart';
import '../models/result_status.dart';
import 'own_items.dart';

const Map<FindingKind, String> _kindNames = {
  FindingKind.definite: 'found',
  FindingKind.trace: 'trace',
  FindingKind.suspicious: 'suspicious',
  FindingKind.unclear: 'unclear',
};

/// Yeni sonucun cümleleri; tarama kaydına yazılır.
/// [incomplete]: ürün bilgisi eksik; [unverified]: barkod metni doğrulanamadı.
List<String> speechLines(
  AnalysisResult result, {
  bool incomplete = false,
  bool unverified = false,
}) {
  // Küme aynı cümleyi ikinci kez eklemez, sırayı korur.
  final lines = <String>{
    'status.${result.status.name}',
    if (result.unreadable) 'note.unreadable',
    if (result.unverified || unverified) 'note.unverified',
    if (incomplete) 'note.incomplete',
  };
  // Önce kesin olanlar. Bir hassasiyet yalnız en ciddi türüyle söylenir.
  final said = <String>{};
  for (final MapEntry(key: kind, value: name) in _kindNames.entries) {
    for (final finding in result.findings) {
      if (finding.kind != kind || !said.add(finding.sensitivityId)) continue;
      // Kullanıcının yazdığı maddenin hazır sesi yoktur.
      final id = isOwnItem(finding.sensitivityId)
          ? 'own'
          : finding.sensitivityId;
      lines.add('$name.$id');
    }
  }
  if (result.findings.isEmpty) {
    if (result.noSensitivitiesSelected) {
      lines.add('no_selection');
    } else if (result.status == ResultStatus.safe) {
      lines.add('none');
    }
  }
  return lines.toList();
}

/// Sonuç ekranında okunacak bütün cümleler.
/// [saved]: kayıttaki cümleler; SPEC 1.18 öncesi kayıtta null.
List<String> recordSpeech(
  ResultStatus status,
  List<String>? saved, {
  bool stale = false,
}) => [
  if (stale) 'stale',
  ...saved ?? ['status.${status.name}', 'details_on_screen'],
  'check_package',
];

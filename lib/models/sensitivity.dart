// Hassasiyetlerin modelleri: seçilebilen madde ve kategorisi. Saf Dart.

// Bir hassasiyet: veritabanında saklanan sabit kimlik + ekranda görünen ad.
class Sensitivity {
  const Sensitivity(this.id, this.name, [this.hint]);

  /// Değişmeyen İngilizce kimlik, ör. 'gluten'. Veritabanına bu yazılır.
  final String id;

  /// Kullanıcıya gösterilen Türkçe ad, ör. 'Gluten'.
  final String name;

  /// Profilde adın altında görünen kısa açıklama.
  final String? hint;
}

/// Profildeki bir kategori, ör. "Alerjiler".
class SensitivityGroup {
  const SensitivityGroup(this.title, this.items);

  final String title;
  final List<Sensitivity> items;
}

// SPEC 1.15'te parçalara ayrılan eski kimlikler.
const Map<String, List<String>> _legacyIds = {
  'lactose': ['milk', 'lactose_intolerance'],
  'fish_shellfish': ['fish', 'crustaceans', 'molluscs'],
  'mustard_celery': ['mustard', 'celery'],
};

/// Eski birleşik kimlikleri parçalarının hepsine çevirir; koruma azalmaz.
Set<String> expandLegacyIds(Iterable<String> ids) => {
  for (final id in ids) ...(_legacyIds[id] ?? [id]),
};

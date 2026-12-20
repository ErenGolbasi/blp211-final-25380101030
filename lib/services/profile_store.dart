// Profil seçimleri deposu arayüzü ve test için bellekte çalışan sürümü.
import 'sqflite_profile_store.dart';

abstract class ProfileStore {
  // Final değil: testlerde sahte depoyla değiştirilebilir.
  static ProfileStore instance = SqfliteProfileStore();

  /// Kullanıcının kayıtlı hassasiyet kimliklerini döndürür (yoksa boş küme).
  Future<Set<String>> load(int userId);

  /// Kullanıcının seçimlerini verilen kimliklerle değiştirir.
  Future<void> save(int userId, Set<String> sensitivityIds);
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryProfileStore implements ProfileStore {
  final Map<int, Set<String>> _selections = {};

  @override
  Future<Set<String>> load(int userId) async =>
      Set.of(_selections[userId] ?? const <String>{});

  @override
  Future<void> save(int userId, Set<String> sensitivityIds) async {
    // Kopya saklanır; ekrandaki küme sonradan değişse de kayıt değişmez.
    _selections[userId] = Set.of(sensitivityIds);
  }
}

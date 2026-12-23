// Profil seçimleri deposu arayüzü ve test için bellekte çalışan sürümü.
import 'firestore_account_store.dart';

abstract class ProfileStore {
  // Final değil: testlerde sahte depoyla değiştirilebilir.
  static ProfileStore instance = FirestoreAccountStore.instance;

  /// Hesapta kayıtlı hassasiyet kimlikleri (seçim yoksa boş küme).
  /// Okunamazsa hata verir: boş küme dönseydi tarama yanlışlıkla yeşil olurdu.
  Future<Set<String>> load(String userId);

  /// Hesabın seçimlerini verilen kimliklerle değiştirir.
  Future<void> save(String userId, Set<String> sensitivityIds);
}

/// Seçimleri okur; okunamazsa null. Yalnız eski sonuçların uyarısı içindir:
/// taramada kullanılmaz, orada hata taramayı durdurmalıdır.
Future<Set<String>?> loadSelectionsOrNull(String userId) async {
  try {
    return await ProfileStore.instance.load(userId);
  } catch (_) {
    return null;
  }
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryProfileStore implements ProfileStore {
  final Map<String, Set<String>> _selections = {};

  @override
  Future<Set<String>> load(String userId) async =>
      Set.of(_selections[userId] ?? const <String>{});

  @override
  Future<void> save(String userId, Set<String> sensitivityIds) async {
    // Kopya saklanır; ekrandaki küme sonradan değişse de kayıt değişmez.
    _selections[userId] = Set.of(sensitivityIds);
  }
}

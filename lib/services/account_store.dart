// Hesap belgesi arayüzü: kullanıcı adı ve açık rıza kaydı.
// Gerçek sürüm: firestore_account_store.dart

/// Aydınlatma metninin sürümü. Metin önemli ölçüde değişirse artırılır;
/// hangi hesabın hangi metni onayladığı böylece bilinir.
const int consentVersion = 1;

class Account {
  const Account({
    required this.username,
    required this.consentVersion,
    required this.consentAt,
  });

  final String username;
  final int consentVersion;
  final DateTime? consentAt;
}

abstract class AccountStore {
  /// Hesap belgesi; hesap henüz tamamlanmadıysa null.
  /// Var olup olmadığı öğrenilemezse (internet yok) hata verir.
  Future<Account?> loadAccount(String userId);

  /// Kullanıcı adını ve verilen onayı kaydeder.
  Future<void> createAccount(String userId, String username);

  /// Belgeyi (hassasiyet seçimleri dahil) kalıcı olarak siler.
  Future<void> deleteAccount(String userId);

  /// Çıkışta çağrılır: açık dinleyiciler kapanır.
  Future<void> close();
}

/// Testlerde kullanılan, veritabanı gerektirmeyen depo.
class InMemoryAccountStore implements AccountStore {
  final Map<String, Account> _accounts = {};

  /// true: her okuma ve yazma hata verir.
  bool fail = false;

  int get count => _accounts.length;

  void _check() {
    if (fail) throw Exception('veritabanı hatası');
  }

  @override
  Future<Account?> loadAccount(String userId) async {
    _check();
    return _accounts[userId];
  }

  @override
  Future<void> createAccount(String userId, String username) async {
    _check();
    _accounts[userId] = Account(
      username: username,
      consentVersion: consentVersion,
      consentAt: DateTime.now(),
    );
  }

  @override
  Future<void> deleteAccount(String userId) async {
    _check();
    _accounts.remove(userId);
  }

  @override
  Future<void> close() async {}
}

// Bir hassasiyet: veritabanında saklanan sabit kimlik + ekranda görünen ad.
class Sensitivity {
  const Sensitivity(this.id, this.name);

  /// Değişmeyen İngilizce kimlik, ör. 'gluten'. Veritabanına bu yazılır.
  final String id;

  /// Kullanıcıya gösterilen Türkçe ad, ör. 'Gluten'.
  final String name;
}

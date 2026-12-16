// Uygulamadaki bütün Türkçe yazılar burada durur; ekranlar buradan okur.
// Böylece bir yazıyı değiştirmek için tek yere bakmak yeterli olur.
class AppStrings {
  AppStrings._(); // Bu sınıftan nesne üretilmez.

  static const String appName = 'Okibi';

  // Giriş / hesap oluşturma.
  static const String username = 'Kullanıcı adı';
  static const String password = 'Şifre';
  static const String passwordRepeat = 'Şifre tekrar';
  static const String login = 'Giriş yap';
  static const String createAccount = 'Hesap oluştur';
  static const String save = 'Kaydet';
  static const String logout = 'Çıkış';

  // Hata ve bilgi mesajları.
  static const String loginError = 'Kullanıcı adı veya şifre hatalı';
  static const String usernameTooShort =
      'Kullanıcı adı en az 3 karakter olmalı';
  static const String passwordTooShort = 'Şifre en az 6 karakter olmalı';
  static const String passwordsDoNotMatch = 'Şifreler uyuşmuyor';
  static const String usernameTaken = 'Bu kullanıcı adı alınmış';
  static const String accountCreated =
      'Hesap oluşturuldu, giriş yapabilirsiniz';
  static const String saved = 'Kaydedildi';
  static const String checkPackage = 'Ambalajı kendiniz de kontrol edin';
  static const String sample = 'Örnek';

  // Alt sekmeler.
  static const String tabHome = 'Ana sayfa';
  static const String tabHistory = 'Geçmiş';
  static const String tabProfile = 'Profil';

  // Ana sayfa düğmeleri.
  static const String scanLabel = 'Etiket tara';
  static const String scanBarcode = 'Barkod okut';
  static const String readSampleBarcode = 'Örnek barkodu oku';

  // İsim alan yazı: hello('Ayşe') → 'Merhaba, Ayşe'.
  static String hello(String name) => 'Merhaba, $name';

  // Profilde seçilebilen 15 hassasiyet (SPEC 5), bu sırayla gösterilir.
  static const List<String> sensitivities = [
    'Gluten',
    'Laktoz',
    'Yumurta',
    'Yer fıstığı',
    'Ağaç kuruyemişleri',
    'Soya',
    'Susam',
    'Balık ve kabuklu deniz ürünleri',
    'Hardal ve kereviz',
    'Sülfit',
    'Vegan',
    'Vejetaryen',
    'Helal',
    'Azo boyalar',
    'MSG',
  ];
}

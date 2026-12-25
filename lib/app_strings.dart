import 'models/analysis.dart';
import 'models/sensitivity.dart';
import 'services/own_items.dart';
import 'services/auth_backend.dart';

// Uygulamadaki bütün Türkçe yazılar burada durur; ekranlar buradan okur.
// Böylece bir yazıyı değiştirmek için tek yere bakmak yeterli olur.
class AppStrings {
  AppStrings._(); // Bu sınıftan nesne üretilmez.

  static const String appName = 'Okibi';

  // Giriş / hesap oluşturma.
  static const String email = 'E-posta';
  static const String username = 'Kullanıcı adı';
  static const String usernameHint = 'Uygulamada görünecek ad';
  static const String password = 'Şifre';
  static const String passwordRepeat = 'Şifre tekrar';
  static const String login = 'Giriş yap';
  static const String createAccount = 'Hesap oluştur';
  static const String save = 'Kaydet';
  static const String logout = 'Çıkış';
  static const String continueWithGoogle = 'Google ile devam et';
  static const String forgotPassword = 'Şifremi unuttum';
  static const String resetSent =
      'Bu adrese ait bir hesap varsa şifre sıfırlama bağlantısı gönderildi. '
      'Gereksiz klasörüne de bakın.';
  static const String accountLoadFailed =
      'Hesap bilgileri alınamadı. İnternet bağlantınızı kontrol edin.';

  // E-posta doğrulama.
  static const String verifyTitle = 'E-postanızı doğrulayın';
  static String verifyBody(String email) =>
      '$email adresine bir bağlantı gönderdik. Bağlantıya dokunun, sonra '
      'buraya dönüp "Doğruladım"a basın.';
  static const String spamTitle = 'E-posta spam klasörüne düşebilir';
  static const String spamBody =
      'Gelen kutunuzda yoksa spam (gereksiz) klasörüne bakın. Oradaysa '
      'e-postayı açıp "Spam değil" seçeneğine dokunun; sonraki '
      'e-postalarımızın gelen kutunuza düşmesine yardımcı olur.';
  static String verifyNotSent(String email) =>
      '$email adresine doğrulama bağlantısı gönderilemedi. '
      '"Tekrar gönder"e basın.';
  static const String verified = 'Doğruladım';
  static const String resend = 'Tekrar gönder';
  static const String verificationSent = 'Doğrulama bağlantısı gönderildi';
  static const String notVerifiedYet =
      'Henüz doğrulanmamış görünüyor. E-postadaki bağlantıya dokunun.';

  // Hesabı tamamlama ve açık rıza.
  static const String setupTitle = 'Hesabınızı tamamlayın';
  static const String privacyNotice = 'Aydınlatma metni';
  static const String consentText =
      'Hassasiyet seçimlerimin ve tarama geçmişimin (sağlık ve inanç bilgisi '
      'sayılabilir) hesabımda saklanmasına ve Google\'ın yurt dışındaki '
      'sunucularına aktarılmasına açık rıza veriyorum.';
  static const String continueLabel = 'Devam et';

  // Tanıtım.
  static const String introSkip = 'Geç';
  static const String introStart = 'Başla';
  static String introPage(int page, int count) => 'Sayfa $page / $count';
  static String introWelcomeTitle(String username) =>
      'Hoş geldiniz, $username';
  static const String introWelcomeBody =
      'Okibi, paketli ürünün içindekiler listesini sizin yerinize okur ve '
      'size uygun olup olmadığını nedeniyle söyler.';
  // Karşılama sayfasındaki örnek etiket: kırmızı bölüm ayrı yazılır.
  static const String introLabelStart = 'İçindekiler: şeker, ';
  static const String introLabelFound = 'buğday unu';
  static const String introLabelEnd = ', kakao yağı, tuz, vanilin';
  static const String introLabelReason = 'Buğday unu: gluten içerir';
  static const String introPickTitle = 'Nelere dikkat edelim?';
  static const String introPickBody =
      'Seçtiklerinizi her üründe ararız. Sonra Profil\'den '
      'değiştirebilirsiniz.';
  static const String introShowAll = 'Tümünü göster';
  static const String introPickFailed =
      'Seçimleriniz şu an okunamadı. Hassasiyetlerinizi Profil\'den seçin.';
  static String introContinueWith(int count) =>
      count == 0 ? 'Seçmeden devam et' : '$count seçimle devam et';
  static const String introScanTitle = 'Nasıl taratılır?';
  static const String introBarcodeBody =
      'Ambalajdaki çizgili kodu okutun. En hızlı yol budur, internet gerekir.';
  static const String introLabelBody =
      'Barkod bulunamazsa "İçindekiler" yazan bölümü çekin. İnternetsiz de '
      'çalışır.';
  static const String introColorsTitle = 'Renkler ne demek?';
  static const String introSafeBody = 'Seçtiğiniz maddelere rastlanmadı.';
  static const String introCautionBody =
      'Eser miktarda olabilir ya da emin olunamadı.';
  static const String introDangerBody =
      'Seçtiğiniz bir madde var; hangisi olduğu yazar.';
  static const String introReplay = 'Tanıtımı yeniden izle';
  static const String introReplayHint = 'Seçim, tarama ve renkler';

  // Hesap silme.
  static const String deleteAccount = 'Hesabımı sil';
  static const String deleteAccountTitle = 'Hesabınız silinsin mi?';
  static const String deleteAccountBody =
      'Hassasiyetleriniz, geçmişiniz ve hesabınız kalıcı olarak silinir. '
      'Bu işlem geri alınamaz.';
  static const String deleteWithPassword = 'Onaylamak için şifrenizi yazın.';
  static const String deleteWithGoogle =
      'Onaylamak için Google hesabınızı seçmeniz istenecek.';
  static const String accountDeleted = 'Hesabınız silindi';

  // Hata ve bilgi mesajları.
  static const String loginError = 'E-posta veya şifre hatalı';
  static const String unexpectedError =
      'Bir sorun oluştu, lütfen tekrar deneyin';
  static const String usernameLength = 'Kullanıcı adı 3-30 karakter olmalı';
  static const String passwordTooShort = 'Şifre en az 6 karakter olmalı';
  static const String passwordsDoNotMatch = 'Şifreler uyuşmuyor';
  static const String emailInUse = 'Bu e-postayla açılmış bir hesap var';
  static const String invalidEmail = 'Geçerli bir e-posta adresi yazın';
  static const String authOffline = 'Bunun için internet bağlantısı gerekli';
  static const String tooManyRequests =
      'Çok fazla deneme yapıldı, biraz sonra tekrar deneyin';

  // Giriş hatasının yazısı; null: gösterilecek bir şey yok.
  static String? authError(AuthError error) => switch (error) {
    AuthError.wrongCredentials => loginError,
    AuthError.emailInUse => emailInUse,
    AuthError.invalidEmail => invalidEmail,
    AuthError.weakPassword => passwordTooShort,
    AuthError.passwordsDoNotMatch => passwordsDoNotMatch,
    AuthError.usernameLength => usernameLength,
    AuthError.offline => authOffline,
    AuthError.tooManyRequests => tooManyRequests,
    AuthError.cancelled => null,
    AuthError.unknown => unexpectedError,
  };

  static const String saved = 'Kaydedildi';
  static const String checkPackage = 'Ambalajı kendiniz de kontrol edin';

  // Coin ve market.
  static const String tabMarket = 'Market';
  static const String coinsLabel = 'Coin sayınız';
  static String coinsEarned(int coins) => '+$coins coin kazandınız';
  static String coinPrice(int coins) => '$coins coin';
  static String coinsToday(int scans, int limit) =>
      'Bugün $scans/$limit tarama coin kazandırdı';
  static const String coinsHow =
      'Sonuç veren her tarama 10 coin kazandırır. Aynı barkod günde bir kez '
      'sayılır.';
  static const String looksTitle = 'Temalar';
  static const String looksRowHint = 'Uygulamanın görünüşünü seçin';
  static const String looksNote =
      'Her temanın açık ve koyu hâli vardır; Ana sayfadaki güneş/ay '
      'anahtarı hepsinde çalışır.';
  static const Map<String, String> lookNames = {
    'okibi': 'Okibi moru',
    'okyanus': 'Okyanus',
    'gun_batimi': 'Gün batımı',
    'gul': 'Gül',
    'grafit': 'Grafit',
  };
  static const Map<String, String> lookAbouts = {
    'okibi': 'Mor ışıklar, yuvarlak düğmeler',
    'okyanus': 'Dalgalar ve deniz kabuğu düğme',
    'gun_batimi': 'Batan güneş, yumuşak kareler',
    'gul': 'Süzülen yapraklar, çiçek düğme',
    'grafit': 'İnce ızgara, kesik köşeler',
  };
  static const String devAddCoins = '+100 coin (geliştirme)';
  static const String fontsTitle = 'Yazı tipleri';
  static const String fontsRowHint = 'Uygulamanın yazısını seçin';
  static const String fontSample = 'Buğday unu, süt, şeker: içindekiler';
  static const String licenses = 'Lisanslar';
  static const Map<String, String> fontNames = {
    'telefon': 'Okibi yazısı',
    'atkinson': 'Atkinson',
    'grandstander': 'Tombul',
    'courier': 'Daktilo',
    'pixelify': 'Piksel',
    'audiowide': 'Uzay',
    'lora': 'Kitap',
    'caveat': 'El yazısı',
  };
  static const Map<String, String> fontAbouts = {
    'telefon': 'Telefonunuzun kendi yazısı',
    'atkinson': 'Harfleri kolay ayırt edilir',
    'grandstander': 'Çizgi film gibi, neşeli',
    'courier': 'Eski daktilo harfleri',
    'pixelify': 'Eski oyunlar gibi kare kare',
    'audiowide': 'Bilim kurgu havasında',
    'lora': 'Roman sayfası gibi, zarif',
    'caveat': 'Defterden çıkmış gibi',
  };
  static const String buy = 'Satın al';
  static const String use = 'Kullan';
  static const String inUse = 'Kullanılıyor';
  static const String locked = 'Kilitli';
  static const String seeInMarket = 'Markette gör';
  static const String notEnoughTitle = 'Coin yetmiyor';
  static String buyTitle(String name) => '$name alınsın mı?';
  static String buyBody(int price, int left) =>
      '$price coin harcanır, $left coininiz kalır. Geri alınamaz.';
  static String coinsMissing(int coins) =>
      '$coins coin daha gerekiyor. Ürün taradıkça kazanırsınız.';
  static String bought(String name) => '$name alındı';
  static String lockedTitle(String name) => '$name kilitli';
  static String lockedBody(int price) =>
      'Marketten $price coine alabilirsiniz.';

  // Ana sayfadaki güneş/ay anahtarı.
  static const String lightTheme = 'Açık tema';

  // Paylaşma: kart ürünü anlatır, "size uygun değil" demez.
  static const String share = 'Paylaş';
  static const String shareTitle = 'Bu kart gönderilecek';
  static const String sharePrivacy =
      'Karttaki maddelerden neye dikkat ettiğiniz anlaşılabilir. Yalnız '
      'güvendiğiniz kişilerle paylaşın.';
  static const String shareFailed = 'Kart paylaşılamadı.';
  static const String shareDanger = 'Aranan madde var';
  static const String shareCaution = 'Kontrol edilmeli';
  static const String shareSafe = 'Aranan maddelere rastlanmadı';
  static const String ownItemReason = 'yasaklı listenizde';
  static const String shareOwnItem = 'istenmeyen madde';
  static const String shareNote =
      'Bu sonuç, paylaşan kişinin seçtiği maddelere göredir. Sizin '
      'hassasiyetleriniz için farklı olabilir.';
  static const String shareCheck = 'Ambalajı kendiniz de kontrol edin.';
  static String shareMore(int count) => 've $count madde daha';
  static String shareMessage(String? product, String status) =>
      'Okibi: ${product == null ? '' : '$product – '}$status. $shareCheck';

  // Sesli okuma. Okunan cümlelerin metni burada değil, tool/voices içindedir.
  static const String readAloud = 'Sesli oku';
  static const String stopReading = 'Durdur';
  static const String readAloudFailed = 'Ses çalınamadı.';
  static const String speechTitle = 'Sesli okuma';
  static const String voicesShopTitle = 'Sesler';
  static const String listen = 'Dinle';
  static String voiceTitle(String name, String language) =>
      '$name (${languageNames[language] ?? language})';
  static const String speechRowHint = 'Sonucu okuyacak sesi seçin';
  static const String autoRead = 'Yeni sonuçları otomatik oku';
  static const String autoReadHint =
      'Tarama bitince sonuç kendiliğinden okunur.';
  static const String voicesTitle = 'Size kim okusun?';
  static const String voiceNote =
      'Birine dokunun, kendini tanıtsın. Sonuç onun dilinde okunur; ekran '
      'Türkçe kalır.';
  static const String voiceAiNote =
      'Bu kişiler gerçek değildir: portreler çizim, sesler yapay zeka '
      'üretimidir. İnternet gerekmez.';
  static const Map<String, String> languageNames = {
    'tr': 'Türkçe',
    'en': 'İngilizce',
    'de': 'Almanca',
  };

  // Alt sekmeler.
  static const String tabHome = 'Ana sayfa';
  static const String tabHistory = 'Geçmiş';
  static const String tabStats = 'İstatistik';
  static const String tabProfile = 'Profil';

  // Ana sayfa düğmeleri.
  static const String scanLabel = 'Etiket tara';
  static const String readingLabel = 'Etiket okunuyor…';
  static const String scanBarcode = 'Barkod okut';

  // Barkod okuma ve ürün arama.
  static const String barcodeHint = 'Barkodu çerçeveye alın';
  static const String searchingProduct = 'Ürün aranıyor…';
  static const String downloadingTranslator =
      'Çeviri dil paketi indiriliyor (yaklaşık 30 MB)…';
  static const String productNotFound =
      'Ürün bulunamadı, etiketi fotoğraflayın';
  static const String scanTheLabel = 'Etiketi çek';
  static const String notFoundHint =
      'Ambalajdaki "İçindekiler" bölümünü çekerek devam edebilirsiniz.';
  static const String offlineTitle = 'İnternet erişimi yok';
  static const String offlineHint =
      'İnterneti açıp tekrar deneyin ya da etiketi tarayın.';
  static const String retry = 'Tekrar dene';

  // Barkod sonucunun alt notları.
  static const String offSource = 'Kaynak: Open Food Facts';
  static const String offVolunteers = 'Bu bilgileri gönüllüler girer.';
  static const String translationNote =
      'İngilizce metin Google çevirisiyle de kontrol edildi '
      '(powered by Google Translate).';

  // Barkod sonucunda sarının sözlükten gelmeyen nedenleri.
  static const String translationFailedLine =
      'Çeviri yapılamadı; İngilizce metin tam doğrulanamadı. '
      'Birazdan tekrar deneyin.';
  static const String otherLanguageLine =
      'Türkçe ya da İngilizce içindekiler yok; etiketi fotoğraflayın.';
  static const String noIngredientsTextLine =
      'Bu ürünün içindekiler metni yok; etiketi fotoğraflayın.';
  static const String unverifiedTextLine =
      'İçindekiler metni doğrulanamadı; etiketi fotoğraflayın.';
  static const String unknownAllergenLine =
      "Open Food Facts'te tanınmayan bir alerjen bilgisi var; "
      'ambalajı kontrol edin.';

  // Sonuç sayfası.
  static const String resultTitle = 'Sonuç';
  static const String noRiskFound =
      'Seçtiğiniz hassasiyetlerle eşleşen madde bulunamadı.';

  // Uygulama içi kamera ve "İçindekiler bulunamadı" penceresi.
  static const String cameraHint =
      'Yalnızca "İçindekiler" yazan bölümü çerçeveye alın';
  static const String cameraPermissionNeeded =
      'Kamera izni gerekli. Ayarlardan Okibi\'ye kamera izni verin.';
  static const String noIngredientsTitle = 'İçindekiler bölümü bulunamadı';
  static const String noIngredientsBody =
      'Lütfen yalnızca "İçindekiler" yazan bölümü çekin.';
  static const String retake = 'Tekrar çek';
  static const String close = 'Kapat';
  static const String takePhoto = 'Fotoğraf çek';

  // Galeriden seçme ve kırpma ekranı.
  static const String gallery = 'Galeri';
  static const String cropHint =
      'Köşeleri sürükleyin, yalnız "İçindekiler" bölümü kalsın';
  static const String readLabel = 'Etiketi oku';
  static const String photoNotOpened =
      'Fotoğraf açılamadı. Başka bir fotoğraf seçin.';

  // Analiz sonucu ve geliştirme deneme sayfası.
  static const String unreadableText =
      'Metin okunamadı ya da çok kısa, etiketi yeniden çekin.';
  static const String unverifiedLabelLine =
      'İçindekiler metni doğrulanamadı; etiketi yeniden çekin.';
  static const String noSensitivitiesSelected = 'Profilde hassasiyet seçilmedi';
  static const String devTryText = 'Metni dene (geliştirme)';

  // Etiket kamerası: yuvarlak paket ve netlik.
  static const String roundPackage = 'Yuvarlak paket';
  static const String roundHint =
      'Şişenin iki kenarını beyaz çizgilere oturtun';
  static const String torch = 'Fener';
  static const String holdStill = 'Sabit tutun…';
  static const String analyze = 'Analiz et';
  static const String pasteIngredients = 'İçindekiler metnini yapıştırın';
  static const String resultSafe = 'Uygun görünüyor';
  static const String resultCaution = 'Dikkat';
  static const String resultDanger = 'Uygun değil';
  static const String freeClaimsTitle = 'Etikete göre içermiyor';

  // Open Food Facts'in alerjen etiketinden gelen bulguda "madde" yerine yazılır.
  static const String offTagSource = 'Open Food Facts alerjen bilgisi';

  // Geçmiş sekmesi.
  static const String historyEmpty = 'Henüz tarama yok';
  static const String recentScans = 'Son taramalar';
  static const String labelPhoto = 'Etiket fotoğrafı';
  static const String barcodeProduct = 'Barkodlu ürün';
  static const String clearHistory = 'Tümünü sil';
  static const String clearHistoryTitle = 'Tüm geçmiş silinsin mi?';
  static const String clearHistoryBody = 'Bu işlem geri alınamaz.';
  static const String clearKeepsSafe = 'Güvenli ürünleriniz silinmez.';
  static const String searchProduct = 'Ürün ara';
  static const String clearSearch = 'Aramayı temizle';
  static const String filterAll = 'Tümü';
  static const String filterSafe = 'Uygun';
  static const String historyNoMatch = 'Eşleşen kayıt yok';
  static const String editName = 'Adı düzenle';

  // Güvenli ürünlerim (favoriler).
  static const String safeProducts = 'Güvenli ürünlerim';
  static const String noSafeProducts =
      'Henüz güvenli ürün eklemediniz. Yeşil bir sonucu açıp '
      '"Güvenli ürünlerime ekle"ye dokunun.';
  static const String addSafeProduct = 'Güvenli ürünlerime ekle';
  static const String inSafeProducts = 'Güvenli ürünlerimde';
  static const String deleteSafeTitle = 'Güvenli ürün silinsin mi?';
  static const String deleteSafeBody =
      'Bu kayıt geçmişten ve Güvenli ürünlerim\'den kalkar.';

  // İstatistik sekmesi ve Ana sayfadaki sonuç kutusu.
  static const String scanResults = 'Tarama sonuçlarınız';
  static const String last30Days = 'Son 30 gün';
  static const String scansUnit = 'tarama';
  static const String topTriggers = 'En çok karşınıza çıkanlar';
  static const String topTriggersHint = 'Kaç taramada uyarı verdi';
  static const String noTriggers = 'Uyarı veren bir hassasiyet yok';
  static const String noScansInPeriod = 'Son 30 günde tarama yok';
  static const String statLabels = 'etiket';
  static const String statBarcodes = 'barkod';
  static const String statFavorites = 'güvenli ürün';
  static String withoutDetail(int count) =>
      '$count eski taramada neyin uyarı verdiği kayıtlı değil.';

  // Güncelliğini yitiren yeşil sonuç.
  static const String scanAgain = 'Yeniden tarayın';
  static const String staleTitle = 'Bu sonuç güncel olmayabilir';
  static const String staleProfile =
      'Profiliniz bu taramadan sonra değişmiş olabilir. Ürünü yeniden tarayın.';
  static const String staleLaterScan =
      'Aynı barkodun daha yeni taraması yeşil çıkmadı. Son sonuca bakın ya da '
      'ürünü yeniden tarayın.';
  static const String delete = 'Sil';
  static const String cancel = 'Vazgeç';

  // Sonuç sayfasında adsız taramanın ürün adı penceresi.
  static const String productNameTitle = 'Ürünün adı ne?';
  static const String productNameHint = 'Örn. Kakaolu bisküvi';
  static const String skip = 'Atla';

  static const List<String> _months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  // Tarih ve saat: dateTime(...) → '23 Aralık 2026, 14:10'.
  static String dateTime(DateTime time) {
    // Saat ve dakika hep iki haneli yazılır: 9 → '09'.
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final month = _months[time.month - 1];
    return '${time.day} $month ${time.year}, $hour:$minute';
  }

  // İsim alan yazı: hello('Ayşe') → 'Merhaba, Ayşe'.
  static String hello(String name) => 'Merhaba, $name';

  // Profilde seçilebilen 28 hassasiyet (SPEC 5), kategorilere göre.
  // Kimlik (soldaki) veritabanına yazılır; adı (ortadaki) ekranda görünür.
  static const List<SensitivityGroup> sensitivityGroups = [
    SensitivityGroup('Alerjiler', [
      Sensitivity('gluten', 'Gluten'),
      Sensitivity(
        'milk',
        'Süt',
        'Süt alerjisi: laktozsuz süt de uygun değildir',
      ),
      Sensitivity('egg', 'Yumurta'),
      Sensitivity('peanut', 'Yer fıstığı'),
      Sensitivity('tree_nuts', 'Ağaç kuruyemişleri', 'Fındık, ceviz, badem…'),
      Sensitivity('soy', 'Soya'),
      Sensitivity('sesame', 'Susam'),
      Sensitivity('fish', 'Balık'),
      Sensitivity('crustaceans', 'Kabuklular', 'Karides, yengeç, ıstakoz…'),
      Sensitivity('molluscs', 'Yumuşakçalar', 'Midye, kalamar, ahtapot…'),
      Sensitivity('mustard', 'Hardal'),
      Sensitivity('celery', 'Kereviz'),
      Sensitivity('lupin', 'Acı bakla', 'Lupin'),
      Sensitivity('sulfite', 'Sülfit'),
    ]),
    SensitivityGroup('Beslenme', [
      Sensitivity('lactose_intolerance', 'Laktoz', 'Laktozsuz süt uygundur'),
      Sensitivity('vegan', 'Vegan'),
      Sensitivity('vegetarian', 'Vejetaryen'),
      Sensitivity('pescatarian', 'Pesketaryen', 'Et yok, balık var'),
      Sensitivity('halal', 'Helal'),
    ]),
    SensitivityGroup('Katkılar', [
      Sensitivity('azo_dyes', 'Azo boyalar'),
      Sensitivity('msg', 'MSG'),
      Sensitivity('nitrite', 'Nitrit/nitrat', 'E249–E252'),
      Sensitivity('palm_oil', 'Palm yağı'),
      Sensitivity('corn_syrup', 'Mısır şurubu', 'Glikoz-fruktoz şurubu'),
      Sensitivity('caffeine', 'Kafein'),
    ]),
    SensitivityGroup('Diğer', [
      Sensitivity('cocoa', 'Kakao'),
      Sensitivity('mushroom', 'Mantar'),
      Sensitivity('yeast', 'Maya'),
    ]),
  ];

  // Bütün hassasiyetler tek listede.
  static final List<Sensitivity> sensitivities = [
    for (final group in sensitivityGroups) ...group.items,
  ];

  // Tanıtımda hazır duran, sık seçilen hassasiyetler.
  static const List<String> commonSensitivityIds = [
    'gluten', 'milk', 'lactose_intolerance', 'egg', 'peanut', //
    'tree_nuts', 'soy', 'vegan', 'vegetarian', 'halal',
  ];

  // Kendi yasaklı maddelerim.
  static const String ownItemsTitle = 'Kendi yasaklı maddelerim';
  static const String ownItemsNote =
      'Yalnız yazdığınız kelime aranır, eş anlamlıları bilinmez. '
      'Birden çok maddeyi virgülle ayırın.';
  static const String ownItemHint = 'Örn. tarçın, kivi, E330';
  static const String addOwnItem = 'Ekle';
  static const String ownItemInvalid =
      'Her madde 3-40 karakter olmalı ve harf içermeli.';
  static const String ownItemsFull = 'En fazla 30 madde ekleyebilirsiniz.';
  static const String _ownList = 'yasaklı listeniz';

  // Kategori başlığının altı: selectedCount(3) → '3 seçili'.
  static String selectedCount(int count) =>
      count == 0 ? 'Seçim yok' : '$count seçili';

  // Listelerde görünen ad; kullanıcının kendi maddesinde maddenin kendisi.
  static String sensitivityLabel(String id) =>
      isOwnItem(id) ? ownItemName(id) : _sensitivityName(id);

  // Kimliğe karşılık gelen Türkçe hassasiyet adı; bulunmazsa kimliğin kendisi.
  static String _sensitivityName(String id) {
    if (isOwnItem(id)) return _ownList;
    for (final s in sensitivities) {
      if (s.id == id) return s.name;
    }
    return id;
  }

  // İlk harfi Türkçe kurala göre büyütür: i → İ, ı → I.
  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    final first = text[0];
    final upper = first == 'i'
        ? 'İ'
        : first == 'ı'
        ? 'I'
        : first.toUpperCase();
    return upper + text.substring(1);
  }

  // Beyan satırı: freeClaim('domuz') → 'Domuz içermez'.
  static String freeClaim(String words) => '${_capitalize(words)} içermez';

  // Bir bulguyu kullanıcıya gösterilecek tek cümleye çevirir.
  // description: sözlükteki kuralın açıklaması (ör. "gluten içerir").
  static String describeFinding(Finding f, String description) {
    final word = _capitalize(f.matchedText);
    final name = _sensitivityName(f.sensitivityId);
    switch (f.kind) {
      case FindingKind.definite:
        return '$word: $description.';
      case FindingKind.trace:
        return '$word: eser miktarda bulunabilir ($name).';
      case FindingKind.unclear:
        return '$word: yazı net okunamadı, ambalajda $name için kontrol edin.';
      case FindingKind.suspicious:
        // Laktozda "şüpheli" yalnız ürünün bütünü laktozsuzsa çıkar.
        if (f.sensitivityId == 'lactose_intolerance') {
          return '$word: ürünün laktozsuz olduğu belirtilmiş, '
              'ambalajdan doğrulayın.';
        }
        return '$word: kaynağı belirtilmemiş, $name için uygun olmayabilir.';
    }
  }
}

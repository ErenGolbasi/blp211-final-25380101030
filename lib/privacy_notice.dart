// Aydınlatma metni (KVKK madde 10). Metin önemli ölçüde değişirse
// account_store.dart içindeki consentVersion artırılır.

typedef PrivacySection = ({String title, String body});

// Derlerken verilir: --dart-define=PRIVACY_CONTACT=adres (depoya yazılmaz).
const String _contact = String.fromEnvironment(
  'PRIVACY_CONTACT',
  defaultValue: 'yayımlanan sürümde burada yazacak',
);

const List<PrivacySection> privacyNotice = [
  (
    title: 'Veri sorumlusu',
    body:
        'Okibi uygulamasının geliştiricisi Eren Gölbaşı.\nİletişim: $_contact',
  ),
  (
    title: 'Hangi veriler tutulur?',
    body:
        '• E-posta adresiniz ve şifreniz (şifreyi yalnız giriş sistemi işler, '
        'uygulama görmez ve saklamaz)\n'
        '• Kullanıcı adınız\n'
        '• Seçtiğiniz hassasiyetler (alerjiler sağlık, helal gibi seçimler '
        'inanç bilgisi sayılabilir)\n'
        '• Kendi yazdığınız yasaklı maddeler\n'
        '• Tarama geçmişiniz: tarih, ürün adı, barkod, sonuç ve nedenleri, '
        'tarama anındaki hassasiyetleriniz, güvenli ürün işaretiniz\n'
        '• Coin sayınız, marketten aldıklarınız ve o gün coin kazandıran '
        'barkodlar\n'
        '• Geçmişten sildiğiniz kayıtlar: listede görünmez, hesabınız '
        'silinene kadar hesabınızda saklanır\n'
        '• Açık rızanızın zamanı\n'
        '• Giriş güvenliği için IP adresiniz ve cihaz türünüz (Google tutar)',
  ),
  (
    title: 'Hangi veriler tutulmaz?',
    body:
        'Çektiğiniz ya da galeriden seçtiğiniz fotoğraflar ve etiketten '
        'okunan metin telefonunuzdan çıkmaz ve uygulamada saklanmaz. '
        'Galerinizdeki asıl fotoğraf değişmez. Telefon numaranız istenmez. '
        'Sesli okuma ve tema ayarınız yalnız telefonunuzda durur.',
  ),
  (
    title: 'Neden tutulur?',
    body:
        'Hesabınızı açmak, taradığınız ürünü seçimlerinizle karşılaştırmak ve '
        'verilerinizi başka telefonda da göstermek için. Reklam için '
        'kullanılmaz, satılmaz.',
  ),
  (
    title: 'Hukuki sebep',
    body:
        'E-posta ve kullanıcı adı, hesabın kurulması için gereklidir. '
        'Hassasiyetler ve tarama geçmişi yalnız açık rızanızla işlenir.',
  ),
  (
    title: 'Nerede durur, kime aktarılır?',
    body:
        'Veriler Google\'ın Firebase hizmetinde durur: giriş bilgileri '
        'ABD\'de, kullanıcı adı, seçimler ve geçmiş Almanya\'da. Bu, verinin '
        'yurt dışına aktarılması demektir.\n'
        'Barkod okuttuğunuzda yalnız barkod numarası Open Food Facts '
        'sitesine sorulur. Yazı okuma ve çeviri telefonda yapılır; bu '
        'araçlar Google\'a teknik kullanım bilgisi gönderebilir.\n'
        'Bir sonucu "Paylaş" ile gönderirseniz kart yalnız sizin seçtiğiniz '
        'uygulamaya verilir.',
  ),
  (
    title: 'Ne kadar tutulur?',
    body:
        'Hesabınızı silene kadar. "Hesabımı sil" ile bütün veriler hemen '
        'silinir; Google\'ın yedeklerinden silinmesi 180 günü bulabilir.',
  ),
  (
    title: 'Haklarınız',
    body:
        'KVKK madde 11 uyarınca verilerinizi öğrenme, düzeltilmesini ve '
        'silinmesini isteme, aktarıldığı yerleri bilme ve itiraz etme '
        'hakkınız vardır. Açık rızanızı istediğiniz an Profil > "Hesabımı '
        'sil" ile geri alabilirsiniz.',
  ),
];

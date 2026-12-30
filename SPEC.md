# SPEC.md – Final Projesi Spesifikasyonu (v2.0)

BLP211 Mobil Programlama · Final Projesi


| Ad Soyad | Eren Gölbaşı |
| Öğrenci No | 25380101030 |
| Uygulamanın adı | Okibi |
| Sürüm | 2.0 |
| Tarih | 30.12.2026 |

## 1. Uygulamanın özeti

Okibi, paketli gıdaların içindekiler listesini kendi alerji ve diyet hassasiyetlerine göre kontrol etmek isteyen kişiler içindir. Kullanıcı hassasiyetlerini profiline seçer, ürünün barkodunu okutur ya da etiketin fotoğrafını çeker. Uygulama içindekiler metnini hazır bir sözlükle karşılaştırır, ürünü yeşil, sarı veya kırmızı olarak gösterir ve nedenini sade Türkçeyle açıklar. Böylece küçük puntolu etiketleri ve E kodlarını anlamakta zorlananlar, ürünün kendilerine uygun olup olmadığını saniyeler içinde görür.

## 2. Kapsam

### 2.1 Zorunlu özellikler

1. Kullanıcı, e-posta ve şifreyle ya da Google hesabıyla giriş yapar; ayrıca bir kullanıcı adı seçer. Her hesabın kendi profili ve geçmişi vardır; bunlar hesaba bağlı saklanır ve başka telefondan girilince de gelir.
2. Kullanıcı profilinde kategorilere ayrılmış 28 hassasiyet seçeneği arasından istediklerini işaretler, listede olmayan maddeleri "Kendi yasaklı maddelerim"e yazar ve kaydeder.
3. Kullanıcı kamerayla etiket fotoğrafı çeker ya da galeriden bir fotoğraf seçip kırpar; uygulama yazıyı okuyup sözlükle eşleştirir, ürünü yeşil/sarı/kırmızı gösterir ve riskli maddelerin nedenini yazar.
4. Kullanıcı barkod okutunca ürünün içindekiler bilgisi Open Food Facts'ten alınıp aynı şekilde değerlendirilir; ürün bulunamazsa etiket taramasına yönlendirilir.
5. Yapılan her tarama o hesabın geçmiş listesine kaydedilir ve uygulama kapatılıp açılsa da durur.

### 2.2 Vakit kalırsa

v1.0'da "vakit kalırsa" diye yazılan üç özelliğin hepsi yapıldı:

- Kayıtlı fotoğrafı galeriden seçerek tarama: yapıldı (1.17, K13)
- Sonuç açıklamasının sesli okunması: yapıldı (1.18, K14)
- Hesap ve geçmişin buluta yedeklenmesi: yapıldı (1.12, K7); veriler Firebase'de hesaba bağlı durur

v1.0'da olmayıp sonradan eklenenler (nedenleri 9. bölümde):

- Hesap silme (K8), Güvenli ürünlerim ve geçmişte arama (K9), Kendi yasaklı maddelerim (K10)
- İstatistik (K12), sonucu resimli kart olarak paylaşma (K15), açık ve koyu tema (K16)
- Coin ve Market: temalar, yazı tipleri ve sesler (K17–K20)
- Yeni hesapta kurulumlu tanıtım (K21), Google ile giriş (K22)

### 2.3 Kapsam dışı

- Bu sürümde yapay zeka ve tahmin yok; sonuç yalnızca sözlük ve kural eşleştirmesiyle bulunur.
- Yurt dışı ürünleri yok; yalnızca Türkiye'de satılan ürünler ve Türkçe etiketler desteklenir. Bu etiketlerdeki İngilizce "içermez" beyanları ve yaygın alerjen adları sözlükle tanınıp Türkçe karşılığıyla gösterilir; etiket taramasında tam metin çevirisi yapılmaz. Yalnız barkodla gelen İngilizce içindekiler metni, ek kontrol için telefonun içinde Türkçeye de çevrilir (bkz. 6).
- Telefon numarası istenmez, SMS ile giriş ve Apple (iCloud) ile giriş yok.
- Tıbbi tavsiye ve teşhis yok; uygulama sadece bilgilendirir.
- Bildirim ve hatırlatma yok.
- Okunan etiket metni elle düzeltilmez.
- Aile profili yok; bunun yerine her aile üyesi kendi hesabını açar.

## 3. Ekranlar ve akış

| Ekran | Üzerinde ne var? | Buradan nereye gidilir? |


| Giriş | E-posta ve şifre kutuları, "Giriş yap", "Google ile devam et", "Şifremi unuttum", "Hesap oluştur" düğmeleri, "Aydınlatma metni" bağlantısı | Ana kabuk; e-posta doğrulanmadıysa E-posta doğrulama; kullanıcı adı ve onay yoksa Hesabı tamamla; Hesap oluştur |
| Hesap oluştur | E-posta, şifre, şifre tekrar kutuları, "Hesap oluştur" düğmesi, "Aydınlatma metni" bağlantısı | E-posta doğrulama |
| E-posta doğrulama | Gönderilen bağlantıya dokunmasını söyleyen yazı (gönderilemediyse nedeni), e-postanın spam klasörüne düşebileceğini ve "Spam değil" denmesini isteyen vurgulu uyarı, "Doğruladım", "Tekrar gönder" ve "Çıkış" düğmeleri | Hesabı tamamla; Giriş (Çıkış) |
| Hesabı tamamla | Kullanıcı adı kutusu, "Aydınlatma metni" bağlantısı, boş gelen açık rıza kutusu, "Devam et" (kutu işaretlenmeden kapalı) ve "Çıkış" düğmeleri; e-posta ve Google hesabında ilk girişte bir kez açılır | Tanıtım; Giriş (Çıkış) |
| Tanıtım | Hesap tamamlanınca bir kez açılan dört sayfa: karşılama; "Nelere dikkat edelim?" (sık seçilen hassasiyetler, "Tümünü göster" ile 28 seçenek; seçimler Profil'e kaydedilir); "Nasıl taratılır?" (barkod ve etiket düğmeleri); "Renkler ne demek?" (yeşil, sarı, kırmızı ve "Ambalajı kendiniz de kontrol edin"). "Geç" ile atlanır (yapılmış seçimler yine kaydedilir), kaydırarak ya da geri ile önceki sayfaya dönülür; Profil'deki "Tanıtımı yeniden izle" ile yeniden açılır | Ana kabuk; Profil'den açıldıysa Profil |
| Aydınlatma metni | Hangi verinin neden, nerede tutulduğu ve kullanıcının hakları | Geri ile önceki ekran |
| Ana kabuk | Alt sekme çubuğu (Ana sayfa, Geçmiş, Market, İstatistik, Profil); üst şeritte solda "Çıkış" | Sekmeler arası geçiş, Giriş (Çıkış) |
| Ana sayfa (sekme) | Sağ üstte coin sayısı (dokununca Market) ve güneş/ay anahtarı (açık ve koyu tema), karşılama, seçili hassasiyetler (en çok dört tanesi ve kalan sayısı), büyük yuvarlak "Barkod okut" düğmesi, altında uzun "Etiket tara" düğmesi, "Tarama sonuçlarınız" kutusu (kaç tarama uygun, dikkat ve uygun değil çıktı; üç sütun; dokununca İstatistik; hiç tarama yoksa görünmez), son iki tarama ("Son taramalar"; dokununca Sonuç) | Etiket kamerası, Barkod okuma |
| Etiket kamerası | Sekmelerin üstünde tam ekran açılır; uygulama içi canlı kamera görüntüsü, yol gösteren çerçeve, "Yalnızca \"İçindekiler\" yazan bölümü çerçeveye alın" uyarısı, deklanşör düğmesi (tek dokunuşla arka arkaya 3 kare), fener, dokunarak odaklama, iki parmakla yakınlaştırma, "Yuvarlak paket" seçeneği (kenar çizgileri; kare ayrıca düzleştirilip okunur), "Galeri" düğmesi (kamera izni verilmediyse ya da kamera açılamadıysa da görünür) | Fotoğraf kırpma (Galeri'den fotoğraf seçilince); Sonuç; "İçindekiler" bulunamazsa uyarı ("Tekrar çek" / "Kapat"); geri ile Ana sayfa |
| Fotoğraf kırpma | Galeriden seçilen fotoğraf ve üstünde bütün fotoğrafı saran çerçeve; köşesinden ya da kenarından sürüklenince küçülür, içinden sürüklenince yer değiştirir; "Köşeleri sürükleyin, yalnız \"İçindekiler\" bölümü kalsın" yazısı; "Etiketi oku" düğmesi (çerçeve değiştirilmezse fotoğrafın tamamı okunur) | Sonuç; "İçindekiler" bulunamazsa aynı uyarı; geri ile Etiket kamerası |
| Profil (sekme) | Dört kategoride (Alerjiler, Beslenme, Katkılar, Diğer) 28 hassasiyetin işaretlenebilir listesi; kategoriler açılıp kapanır, başlıkta seçili sayısı yazar; "Kendi yasaklı maddelerim" bölümü (madde yazıp ekleme, çarpıyla silme, "yalnız yazdığınız kelime aranır" notu); "Kaydet" düğmesi; Kaydet'e dokununca "Kaydedildi" bildirimi çıkar ve kullanıcı sekmede kalır; "Sesli okuma" ve "Tanıtımı yeniden izle" satırları; en altta "Aydınlatma metni" ve "Hesabımı sil" (e-posta hesabında şifre, Google hesabında Google ile yeniden doğrulama ister) | Diğer sekmeler; Sesli okuma; Giriş (hesap silinince) |
| Temalar | Profil'den açılır; bütün temaların önizlemesi; alınmış ya da ücretsiz temaya dokununca hemen uygulanır; alınmamış olan kilit simgesiyle soluk görünür, dokununca kilitli olduğunu söyleyen pencere ve "Markette gör" | Market; geri ile Profil |
| Yazı tipleri | Profil'den açılır; her yazı tipi kendi harfleriyle örnek bir satır gösterir; seçme ve kilit Temalar ekranındaki gibidir; altta "Lisanslar" bağlantısı | Market; Lisanslar; geri ile Profil |
| Sesli okuma | "Yeni sonuçları otomatik oku" anahtarı (kapalı gelir); "Size kim okusun?" başlığı altında dile göre gruplanmış altı kişi (Türkçe Ada ve Kaan, İngilizce Emma ve George, Almanca Lena ve Jonas): çizim portre, ad ve kısa tanıtım; ayrıca her dilde kilitli Robot ve Peri (soluk, kilit simgeli; alınmadıysa dokununca "Markette gör" penceresi); kişiye dokununca seçilir ve kendini tanıtır, konuşurken portrenin ağzı oynar, yeniden dokununca susar; kişilerin gerçek olmadığını, seslerin yapay zekayla üretildiğini söyleyen not; seçimler hemen kaydedilir | Geri ile Profil |
| Barkod okuma | Sekmelerin üstünde tam ekran açılır; kamera görüntüsü, barkod çerçevesi, "Barkodu çerçeveye alın" yazısı; barkod okununca "Ürün aranıyor…" bekleme ekranı (dil paketi inerken bunu da yazar) | Sonuç; ürün bulunamazsa Ana kabuk ve "Ürün bulunamadı, etiketi fotoğraflayın" penceresi ("Kapat" / "Etiketi çek"); geri ile Ana sayfa |
| Sonuç | Sekmelerin üstünde tam ekran açılır; renkli durum, riskli maddeler ve nedenleri, etiketin "içermez" dediği maddeler ("Etikete göre içermiyor" başlığı altında), "Ambalajı kendiniz de kontrol edin" uyarısı; yeni tarama coin kazandırdıysa "+10 coin kazandınız" yazısı; üst şeritte "Paylaş" simgesi (paylaşılamayan sonuçta görünmez); durum başlığının hemen altında, riskli maddelerden önce "Sesli oku" düğmesi (okurken "Durdur" olur ve seçilen kişinin portresi konuşur; sayfadan çıkınca ya da uygulama arka plana geçince ses kesilir); barkod sonucunda ayrıca kaynak notları ve çeviri kullanıldıysa çeviri notu; adı olmayan yeni taramada (etiket ya da adsız barkod) "Ürünün adı ne?" penceresi açılır (Kaydet / Atla), ürün adı üstte yazar ve yanındaki kalemle değiştirilir; yeşil sonuçta "Güvenli ürünlerime ekle" düğmesi (profilde hiç hassasiyet seçili değilse çıkmaz); geçmişten açılan yeşil kayıt güncelliğini yitirdiyse kartın üstünde "yeniden tarayın" uyarısı; yeni sonuçta titreşim (kırmızıda daha güçlü) | Geri ile önceki ekran (Ana sayfa veya Geçmiş) |
| Paylaşma penceresi | Gönderilecek resimli kartın önizlemesi, karttan hassasiyetlerin tahmin edilebileceğini söyleyen uyarı, "Paylaş" düğmesi | Telefonun paylaşma penceresi; dışına dokununca ya da geri ile Sonuç |
| Geçmiş (sekme) | Tarama satırları (renk, ürün adı; ad yoksa barkodda "Barkodlu ürün", etikette "Etiket fotoğrafı", tarih-saat, barkod/etiket simgesi), en yeni üstte; üstte ürün adına göre arama ve filtre (Tümü, Güvenli ürünlerim, Uygun, Dikkat, Uygun değil); satıra basılı tutunca ad düzenlenir; favoriler yıldızlıdır; güncelliğini yitiren yeşil kayıt sarı noktalıdır ve "Yeniden tarayın" yazar; satır yana kaydırılınca o kayıt silinir (favoride önce onay sorulur); "Tümünü sil" (onay penceresiyle) favoriler dışındaki kayıtları siler; silinen kayıt listeden kalkar, hesabın veritabanında ayrı bir "silinenler" bölümünde saklanır; kayıt yoksa "Henüz tarama yok" | Sonuç |
| Market (sekme) | Coin sayısı, bugün kaç taramanın coin kazandırdığı ve nasıl kazanıldığı; temalar, yazı tipleri ve sesler: küçük önizleme, ad, fiyat (sesin portresine dokununca kendini tanıtır); alınmamışsa "Satın al" (önce onay sorulur; coin yetmiyorsa kaç coin eksik olduğu yazar), alınmışsa "Kullan", o an kullanılıyorsa "Kullanılıyor" | Diğer sekmeler |
| İstatistik (sekme) | Süre seçimi (Tümü, Son 30 gün); toplam tarama ve renk dağılımı (Uygun, Dikkat, Uygun değil); "En çok karşınıza çıkanlar": en çok uyarı veren beş hassasiyet ya da kendi yasaklı maddeniz; etiket, barkod ve güvenli ürün sayısı; tarama yoksa bunu söyleyen yazı | Diğer sekmeler |

Açılışta önceki oturum açık kaldıysa Giriş atlanır ve Ana kabuk açılır; "Çıkış" oturumu kapatır. Oturumu Firebase tutar, uygulama şifreyi hiçbir yere kaydetmez.

Akış: Giriş ↔ Hesap oluştur → E-posta doğrulama → Hesabı tamamla → Ana kabuk; Giriş → Ana kabuk; Ana kabuk içinde Ana sayfa | Geçmiş | İstatistik | Profil sekmeleri arasında alt çubukla geçilir; Ana sayfa → (Etiket tara | Barkod okuma) → Sonuç → geri → Ana sayfa; Geçmiş → Sonuç → geri → Geçmiş; Çıkış (üst şeritte solda) → Giriş

## 4. Kullanıcı senaryoları

1. Kullanıcı "Hesap oluştur"a dokunup e-posta ve şifre girer; gelen e-postadaki bağlantıya dokunur, kullanıcı adını yazıp onay verir; tanıtımda hassasiyetlerini seçer ve Ana sayfa açılır.
2. Kullanıcı yanlış şifreyle girmeye çalışır; giriş yapılmaz ve "E-posta veya şifre hatalı" uyarısı görünür.
3. Kullanıcı profilinde "Gluten" ve "Vegan"ı işaretleyip kaydeder; seçimler uygulama yeniden açıldığında da işaretli gelir.
4. Kullanıcı içinde buğday unu yazan bir etiketin fotoğrafını çeker; sonuç kırmızı olur ve "buğday unu: gluten içerir" yazar.
5. Kullanıcı "eser miktarda süt içerebilir" yazan bir etiketi tarar; sütten kaçınıyorsa sonuç sarı olur.
6. Kullanıcı bir barkod okutur; ürün bulunursa içindekiler değerlendirilir, bulunamazsa "Ürün bulunamadı, etiketi fotoğraflayın" yazar.
7. Kullanıcı Geçmiş'ten eski bir kayda dokunur; o taramanın sonucu yeniden açılır.
8. Kullanıcı başka bir hesapla giriş yapar; ilk hesabın profilini ve geçmişini görmez.
9. Kullanıcı başka bir telefonda aynı hesapla girer; hassasiyetleri ve geçmişi orada da görünür.
10. Kullanıcı Profil'den hesabını siler; hesabı, profili, geçmişi ve silinen kayıtları veritabanından da silinir.
11. Kullanıcı yeşil çıkan bir ürünü Güvenli ürünlerim'e ekler; sonra profiline yeni bir alerji ekleyince ürün listede "Yeniden tarayın" uyarısıyla görünür.

## 5. Veri

| Bilgi | Alanları |

| Kullanıcı | e-posta ve şifre (yalnız Firebase Authentication'da; uygulama şifreyi görmez, saklamaz), kullanıcı adı, onay sürümü ve zamanı |
| Profil | hesap, seçili hassasiyetler, kullanıcının yazdığı yasaklı maddeler |
| Tarama kaydı | hesap, tarih, kaynak (etiket/barkod), ürün adı (barkoddan ya da kullanıcıdan), durum (yeşil/sarı/kırmızı), riskli maddeler ve nedenleri, etiketin "içermiyor" beyanları, kaynak ve çeviri notları, tarama anındaki hassasiyetler, uyarı veren hassasiyetler, barkod numarası (barkodlu taramada), Güvenli ürünlerim işareti, sesli okunacak cümlelerin kimlikleri |
| Silinen tarama | tarama kaydının alanları, silinme zamanı; ekranda gösterilmez, hesapta durur; hesap silinince silinir |
| Sesli okuma ayarı | seçilen ses, otomatik okuma açık mı; yalnız telefonda durur, hesaba yazılmaz |
| Cüzdan (hesapta) | coin sayısı, satın alınanlar, o gün coin kazandıran taramalar |
| Tema ayarı | hangi tema, hangi yazı tipi, açık mı koyu mu; yalnız telefonda durur, hesaba yazılmaz |
| Sesler (uygulamayla gelir) | ses adı, dili, kadın/erkek, kısa tanıtım, çizim portreler, hazır cümle kayıtları |
| Sözlük (uygulamayla gelir) | hassasiyet adı, anahtar kelimeler ve E kodları, açıklama |

Veri nerede durur? Hesapta: giriş bilgileri Firebase Authentication'da, kullanıcı adı, profil ve geçmiş Cloud Firestore'da kullanıcının kendi bölümünde tutulur. Her kullanıcı yalnız kendi bölümünü okuyup yazabilir (Firestore güvenlik kuralları). Firestore telefonda bir kopya tutar; internet yokken bu kopyayla çalışılır, bağlanınca eşitlenir. Barkod sonucu internetten anlık gelir, kaydedilen sadece tarama sonucudur.

28 hassasiyet, dört kategori:
- Alerjiler (mevzuattaki 14 alerjen): gluten, süt, yumurta, yer fıstığı, ağaç kuruyemişleri, soya, susam, balık, kabuklular, yumuşakçalar, hardal, kereviz, acı bakla, sülfit.
- Beslenme: laktoz, vegan, vejetaryen, pesketaryen, helal.
- Katkılar: azo boyalar, MSG, nitrit/nitrat, palm yağı, mısır şurubu, kafein.
- Diğer: kakao, mantar, maya.

1.15 öncesinde birleşik olan seçimler parçalarının hepsine çevrilir: laktoz → süt + laktoz; balık ve kabuklu deniz ürünleri → balık + kabuklular + yumuşakçalar; hardal ve kereviz → hardal + kereviz.

Süt ve laktoz: süt alerjisinde laktozsuz süt de kırmızıdır. Yalnız laktoz seçiliyse "laktozsuz süt" bulgu sayılmaz; ürünün bütünü için laktozsuz deniyorsa ("Laktoz içermez", laktaz enzimi) süt ürünü sarı gösterilir; etikette ayrıca laktoz ya da laktozsuz olmayan bir süt ürünü geçiyorsa kural değişmez.

Kendi yasaklı maddelerim: en çok 30 madde, her biri 3-40 karakter; virgülle birden çok yazılabilir, "E330" gibi kod olabilir. Kesin geçerse kırmızı, "içerebilir" ise sarı. Yalnız yazılan kelime aranır; eş anlamlılar bilinmez.

Eski yeşil sonuç kuralı: profile sonradan, kaydın bakmadığı bir hassasiyet eklendiyse ya da aynı barkodun daha yeni taraması sarı veya kırmızıysa kayıt güncel sayılmaz ve uyarıyla gösterilir. Kayıtlı sonucun kendisi değiştirilmez.

İstatistik kuralları: sayılar geçmişteki kayıtlardan telefonda hesaplanır, ayrıca saklanmaz ve gönderilmez. Her tarama bir sayılır (aynı ürün iki kez taranırsa iki); silinen kayıt sayılmaz. Renk, tarama anındaki sonuçtur. Bir taramada aynı hassasiyet birden çok maddede geçse de bir sayılır; kırmızı ve sarı uyarıların ikisi de sayılır. 1.16 öncesi kayıtlarda uyarı veren hassasiyet bilgisi yoktur; bunlar yalnız toplamlara girer.

Sesli okuma kuralları: sesler önceden yapay zekayla üretilmiş hazır kayıtlardır ve uygulamayla birlikte gelir; okuma internet istemez, telefonun kendi sesi kullanılmaz. Sırasıyla sonucun durumu, her hassasiyet için bir uyarı, varsa okuma notları ve "Ambalajı kendiniz de kontrol edin" okunur. Cümleler bir insan konuşuyormuş gibi, canlı ve tam cümle olarak yazılır. Bir hassasiyet hem kesin hem eser miktarda geçiyorsa yalnız kesin olan okunur. Ürün adı, etiketteki kelime ve kullanıcının yazdığı madde adı okunmaz; bunun yerine "kendi yasaklı listenize yazdığınız bir madde var" denir. Güncelliğini yitiren sonuçta önce uyarı okunur. Seçilen seste karşılığı olmayan cümle atlanmaz, yerine ayrıntıların ekranda olduğu söylenir; 1.18 öncesi kayıtlarda da böyledir. Ses hangi dildeyse o dilde okunur, ekran Türkçe kalır. Otomatik okuma yalnız yeni taramada çalışır.

Yeni ses ekleme: sesler uygulama paketindeki listeden gelir; yeni sesi yalnız geliştirici ve proje deposuna yetki verdiği kişiler ekler, kullanıcı yalnız listeden seçer. Gerçek bir kişinin ya da karakterin sesi, yazılı izin olmadan eklenmez.

Paylaşma kuralları: sonuç bir resim (kart) ve kısa bir yazı olarak paylaşılır. Kartta ürün adı, durum, en çok altı neden (fazlası "ve N madde daha"), kaynak ve çeviri notları, sonucun paylaşanın seçtiği maddelere göre olduğu notu ve "Ambalajı kendiniz de kontrol edin" yazar. Kart "size uygun" ya da "uygun değil" demez, ürünü anlatır: kırmızıda "Aranan madde var", sarıda "Kontrol edilmeli", yeşilde "Aranan maddelere rastlanmadı". Kullanıcının adı, e-postası ve seçili hassasiyetlerinin listesi karta yazılmaz. Güncelliğini yitirmiş yeşil sonuç ve hiç hassasiyet seçilmeden çıkan sonuç paylaşılamaz. Kart telefonda hazırlanır, yalnız kullanıcının seçtiği uygulamaya verilir; uygulamanın yazdığı geçici resim dosyası paylaşma bitince silinir.

Tema kuralları: uygulama koyu temayla ("Mor Gece") açılır; Ana sayfadaki güneş/ay anahtarı bütün ekranları açık temaya ("Canlı Bento" renkleri: açık lila zemin, beyaz kutular) geçirir, yeniden dokununca koyuya döner. Açık ve koyu hâlin düzeni aynıdır, yalnız renkler değişir. Seçim telefonda saklanır, uygulama yeniden açılınca hatırlanır. Yeşil, sarı ve kırmızının anlamı değişmez; açık temada okunması için koyulaştırılır. Yazıların zeminle karşıtlığı iki temada da en az 4,5:1'dir. Kamera, barkod ve kırpma ekranları ile paylaşılan kart her zaman koyudur.

Coin kuralları: sonuç veren her etiket ya da barkod taraması 10 coin kazandırır. Aynı barkod aynı gün bir kez, bütün taramalar günde en çok 10 kez kazandırır; "İçindekiler bulunamadı", "Ürün bulunamadı" ve okunamayan etiket kazandırmaz. Coin eklenemezse tarama sonucu yine gösterilir. Coin gerçek parayla alınmaz, satılmaz; hiçbir tarama ya da uyarı özelliği coine bağlı değildir. Coin sayısı ve satın alınanlar hesapta durur, hesap silinince silinir. Sunucu kodu olmadığı için güvenlik kuralları yalnız 10'ar artışa ve fiyatı kadar düşen satın almaya izin verir; teknik bilgisi olan biri yine de fazladan coin yazabilir.

Market kuralları: her tema 200 coindir ve hem açık hem koyu hâliyle gelir. Temalar yalnız rengi değil düğme, kutu ve büyük tarama düğmesinin biçimini ve hareketli arka planı da değiştirir; ekranların düzeni, yazılar ve sonuç renklerinin anlamı değişmez. Okibi moru ücretsizdir. Diğerleri: Okyanus (dalgalar, deniz kabuğu biçimli düğme), Gün batımı (batan güneş, yuvarlatılmış kare), Gül (süzülen yapraklar, çiçek), Grafit (ince ızgara, kesik köşeler, altıgen). Yeşil tema yoktur, "uygun" rengiyle karışır. Telefonda seçili temayı giren hesap satın almadıysa Okibi moruna dönülür. Satın alma geri alınamaz.

Yazı tipi kuralları: seçilen yazı tipi bütün ekranlara uygulanır; paylaşılan kart her zaman aynı yazıyla gider. Okibi yazısı (telefonun kendi yazısı) ve harfleri kolay ayırt edilen Atkinson ücretsizdir; markette birbirine benzemeyen altı tarz 100'er coindir: Tombul (Grandstander), Daktilo (Courier Prime), Piksel (Pixelify Sans), Uzay (Audiowide), Kitap (Lora), El yazısı (Caveat). Uyarılar küçük yazıda da okunmalıdır; okunmayan tarz eklenmez. Hepsi uygulamayla gelir, internet gerekmez; bütün Türkçe harfleri içerir. Yazı tipleri SIL Open Font License ile dağıtılır, lisans metinleri uygulamada okunabilir.

Market sesleri: Ada, Kaan, Emma, George, Lena ve Jonas ücretsizdir. Robot ve Peri üç dilde ayrı ayrı satılır (altı ses, her biri 300 coin). Bütün sesler yazıyla tarif edilerek yapay zekayla sıfırdan tasarlanır, gerçek bir kişinin sesi kopyalanmaz; örneklerini geliştirici dinleyip seçer, cümleler ondan sonra üretilir. Her cümle yeniden yazıya dökülür, birebir anlaşılmayan kayıt uygulamaya konmaz. Telefonda seçili ses bu hesapta alınmadıysa Ada'ya dönülür.

## 6. Kısıtlar ve kurallar

- Flutter ile tek kod tabanı olarak yazılacak; hem Android hem iOS telefonlarda çalışacak. Test Android emülatör ve gerçek Android telefonda yapılacak; iOS testi iPhone simülatöründe otomatik cihaz testiyle yapıldı (26.12.2026); gerçek iPhone'da deneme, cihaz imkânı olursa yapılacak.
- Kullanılacak ek paketler: firebase_core, firebase_auth ve google_sign_in (e-posta ve Google ile giriş), cloud_firestore (profil ve geçmişi hesapta tutmak, telefonda çevrimdışı kopya), camera (uygulama içi etiket kamerası), image_picker (galeriden fotoğraf seçmek), google_mlkit_text_recognition (fotoğraftaki yazıyı okumak; cihaz içinde çalışır), mobile_scanner (barkod okumak), http (Open Food Facts sorgusu), google_mlkit_translation (barkodla gelen İngilizce metni cihaz içinde Türkçeye çevirmek). audioplayers (hazır ses kayıtlarını çalmak), shared_preferences (ses ve tema ayarını telefonda tutmak), share_plus (sonuç kartını paylaşmak).
- Bu belgede yazmayan özellik eklenmeyecek.
- Değişken ve sınıf adlarının dili: İngilizce.
- Renk kuralı: kırmızı = hassasiyetle kesin eşleşme; sarı = "içerebilir" ifadesi, şüpheli madde ya da okunamayan metin; yeşil = eşleşme yok. Aynı metin her zaman aynı sonucu verir.
- İngilizce beyanlar ("does not contain", "contains no", "free from", "… free") kırmızı yapmaz, "may contain" sarıdır. Yalnızca bilinen İngilizce kelimeler değerlendirilir.
- "… içermez" beyanları kırmızı yapmaz; emin olunamazsa beyan sayılmaz. Beyan yalnızca uygulamanın tanıdığı kelimeler için algılanır. Aynı madde listede ayrıca gerçek içerik olarak geçiyorsa yine kırmızı olur. Listelenen beyan üreticinindir, uygulama doğrulamaz; listenin gösterilmesi rengi değiştirmez.
- Etiket fotoğrafında "İçindekiler" başlığı (OCR hatalarına toleranslı) bulunamazsa analiz yapılmaz ve renk gösterilmez; kullanıcıya yalnızca o bölümü çekmesi söylenir. Galeriden seçilen fotoğraf tek okumadır; yuvarlak paket düzleştirmesi uygulanmaz. Bulunursa yalnızca başlıktan sonraki metin değerlendirilir. Barkod (Open Food Facts) metni bu kurala tabi değildir.
- Başlık ve alerjen kelimeleri OCR hatalarına toleranslı aranır: bozuk okunan (bir harfi yanlış ya da satır sonunda yarım) alerjen kırmızı değil sarı "yazı net okunamadı" uyarısı verir. Karelerden birinde görülen alerjen sonuca girer.
- "İçindekiler" başlığı en az bir karede okunduysa, başlığı okunamayan karelerde görülen alerjen de atılmaz: sarı "yazı net okunamadı" olur. O karelerden "içermez" beyanı alınmaz.
- Etiket taramasında okunan bölümde sık içindekiler kelimelerinden (şeker, tuz, su, unu, yağ, süt gibi) hiçbiri tam olarak geçmiyorsa sonuç yeşil olmaz ve "İçindekiler metni doğrulanamadı; etiketi yeniden çekin." yazılır.
- Bozuk okuma toleransı 5 harfli kelimelerde yalnız tek harf yanlışsa çalışır (susan → susam); 3-4 harfli kelimeler (süt, soya, arpa gibi) bozuk okunursa tanınmaz.
- İnternet; hesap açma, giriş, hesap silme, verileri hesaba eşitleme, barkod sorgusu ve çeviri dil paketinin bir kez indirilmesi (yaklaşık 30 MB, mobil veride de; ekranda yazar) için kullanılır. Giriş yapmış kullanıcı etiket taramayı ve geçmişi çevrimdışı da kullanır. Etiket fotoğrafı, okunan metin ve çevrilen metin telefondan dışarı gönderilmez. Android'de galeri izni istenmez: uygulama yalnız seçilen fotoğrafın geçici kopyasını alır ve okuduktan sonra siler; galerideki asıl fotoğrafa dokunmaz.
- Hassasiyet seçimleri okunamazsa (örneğin yeni telefonda internet yokken) tarama sonucu gösterilmez; boş seçim sayılıp yanlışlıkla yeşil verilmez.
- E-posta doğrulanmadan ve açık rıza verilmeden hesaba profil ya da tarama verisi yazılmaz. Rızanın geri alınması hesabı silerek yapılır.
- Firebase'in ücretsiz planı kullanılır; ödeme kartı eklenmez, kullanıcıdan ücret alınmaz.
- Open Food Facts sorgusunda uygulamayı tanıtan bir User-Agent (`Okibi/1.0`) gönderilecek; iletişim adresi koda yazılmaz, istenirse derlerken verilir. Sorgu en fazla 8 saniye bekler.
- Barkod değerlendirmesi: Türkçe metin ve İngilizce metin sözlükle analiz edilir; İngilizce metin ayrıca Türkçeye çevrilip yeniden analiz edilir (çeviri yalnız bulgu ekler, silmez). Open Food Facts alerjen etiketleri kesin bulgu, "içerebilir" etiketleri eser bulgusu sayılır.
- Barkodda yeşil yalnızca Türkçe ya da İngilizce metin doğrulandıysa ve bütün kontroller temizse verilir. Çeviri yapılamazsa (60 saniye dolarsa da), metin yalnız başka bir dildeyse ya da hiç metin yoksa sonuç en fazla sarı olur ve nedeni yazılır. Ne metin ne alerjen etiketi varsa ürün bulunamadı sayılır.
- Barkodda Türkçe ya da İngilizce metinde sık içindekiler kelimelerinden (şeker, tuz, su, sugar, salt gibi) hiçbiri geçmiyorsa metin doğrulanmamış sayılır, sonuç yeşil olmaz ve nedeni yazılır.
- Open Food Facts kayıtları gönüllü elinden çıktığı için düzeltilerek okunur: HTML işaretleri ve parçalı harfler ("peyni̇r") temizlenir; metnin dili alan adına göre değil içeriğine göre belirlenir (Fransızca diye kaydedilmiş Türkçe metin de analiz edilir); Türkçe ya da serbest yazılmış alerjen etiketleri ("tr:süt ürünü") sözlükle okunur.
- Besin değerleri tablosundaki "yağ, şeker, tuz" içindekiler listesinin kanıtı sayılmaz (etiket fotoğrafında da). Azerbaycanca metin ya da içine başka dil karışmış, Türkçe veya İngilizce bölümü kısa metin yeşil olmaz.
- Open Food Facts'te tanınmayan bir alerjen ya da "içerebilir" etiketi varsa sonuç yeşil olmaz ve nedeni yazılır.
- Barkodla gelen ürün adında sıra: Türkçe ad, İngilizce ad, kaydın genel adı. Latin harfleriyle yazılmamış ad (örn. Bulgarca "Ети Карам") kullanılmaz; okunabilir ad yoksa ürün adı kullanıcıya sorulur.
- Barkod sonucunda "Kaynak: Open Food Facts" ve "Bu bilgileri gönüllüler girer." yazılır; çeviri kullanıldıysa Google çevirisi atfı da gösterilir.

## 7. Kabul ölçütleri

| No | Özellik | Adım | Beklenen sonuç |

| K1 | Hesap | "Hesap oluştur"da bir e-posta ve "Test1234" şifresiyle hesap aç, gelen bağlantıya dokun, "Doğruladım"a bas, kullanıcı adını yazıp onay ver, tanıtımı geç; çıkış yapıp önce yanlış, sonra doğru şifreyle gir | Yanlış şifrede hata uyarısı çıkar; doğrusunda Ana sayfa açılır |
| K2 | Profil | Profil'de "Gluten" ve "Vegan"ı işaretle, "Kaydet"e dokun; uygulamayı tamamen kapat, aç (oturum hatırlanır, şifre sorulmaz), Profil'e gir | İki seçenek de işaretli durur |
| K3 | Etiket tarama | "Etiket tara"ya dokun; içindekilerinde "buğday unu" yazan bir ürünün etiketini çek | Sonuç kırmızı olur; "buğday unu" ve gluten nedeni görünür |
| K4 | Barkod | "Barkod okut"a dokun; Open Food Facts'te kayıtlı bir ürünün barkodunu (örn. 8690504158912) okut | Ürünün içindekileri değerlendirilir ve sonuç rengi görünür |
| K5 | Barkod bulunamadı | İnterneti kapat, "Barkod okut"a dokun, herhangi bir barkod okut | "Ürün bulunamadı, etiketi fotoğraflayın" yazar (internet yoksa "İnternet erişimi yok" başlığı, "Tekrar dene" ve "Etiketi çek" düğmeleriyle), uygulama kapanmaz |
| K6 | Geçmiş | K3'ten sonra Geçmiş sekmesine gir; uygulamayı kapatıp aç, yeniden bak, kayda dokun | Kayıt listede durur; dokununca K3'teki sonuç aynen açılır |
| K7 | Hesaba eşitleme | K2 ve K3'ten sonra başka bir telefonda (ya da emülatörde) aynı hesapla gir | Hassasiyetler ve geçmiş orada da görünür |
| K8 | Hesap silme | Profil'de "Hesabımı sil"e dokun, doğrula; aynı bilgilerle yeniden girmeyi dene | Hesap ve verileri silinir, giriş yapılamaz |
| K9 | Güvenli ürünlerim | "Gluten" seçiliyken yeşil çıkan bir ürünü Güvenli ürünlerim'e ekle; Geçmiş'te bu filtreyi seç; Profil'de "Yumurta"yı da işaretleyip Geçmiş'e dön; "Tümünü sil"i dene | Ürün filtrede yıldızlı görünür; profil değişince "Yeniden tarayın" yazar; "Tümünü sil" sonrası favori durur |
| K10 | Kendi yasaklı maddelerim | Profil'de "tarçın" yazıp ekle ve kaydet; içindekilerinde tarçın yazan bir ürünün etiketini tara | Sonuç kırmızı olur ve "Tarçın: yasaklı listenizde." yazar; uygulama kapatılıp açılınca madde listede durur |
| K11 | Süt ve laktoz | Yalnız "Laktoz" seçiliyken içindekilerinde "laktozsuz süt" yazan bir ürünü tara; sonra "Süt"ü de seçip yeniden tara | İlkinde süt kırmızı yapmaz; ikincisinde sonuç kırmızı olur |
| K12 | İstatistik | "Gluten" seçiliyken içinde buğday unu olan bir ürün ve uygun çıkan bir ürün tara; Ana sayfaya, sonra İstatistik sekmesine bak; Geçmiş'ten bir kaydı sil | Ana sayfadaki kutuda ve İstatistik'te Uygun ve Uygun değil sayıları birer artar, listede Gluten görünür; kayıt silinince sayı bir azalır |
| K13 | Galeriden seçme | "Etiket tara"da "Galeri"ye dokun, içinde "İçindekiler" bölümü olan bir fotoğraf seç, çerçeveyi o bölüme küçült, "Etiketi oku"ya dokun; galeriye dönüp fotoğrafa bak | Sonuç rengi ve nedeni görünür, kayıt Geçmiş'e yazılır; asıl fotoğraf galeride değişmeden durur |
| K14 | Sesli okuma | Profil > "Sesli okuma"da Kaan'ın portresine dokun ve kendini tanıtmasını dinle; "Gluten" seçiliyken buğday unu geçen bir ürünün sonucunda "Sesli oku"ya dokun, sonra "Durdur"a dokun; otomatik okumayı açıp yeni bir ürün tara | Seçilen ses sonucu ve içinde gluten olduğunu söyler; "Durdur" sesi keser; yeni sonuç kendiliğinden okunur; ayar uygulama kapatılıp açılınca durur |
| K15 | Paylaşma | "Gluten" seçiliyken kırmızı çıkan bir sonuçta "Paylaş" simgesine dokun, önizlemeye bak, "Paylaş"a dokunup bir uygulama seç; sonra Geçmiş'te "Yeniden tarayın" uyarılı bir kaydı aç | Seçilen uygulamaya önizlemedeki kart ve kısa yazı gider; uyarılı kayıtta "Paylaş" simgesi görünmez |
| K16 | Tema | Ana sayfada sağ üstteki anahtara dokun; Geçmiş, İstatistik, Profil ve bir Sonuç sayfasına bak; uygulamayı tamamen kapatıp aç; anahtara yeniden dokun | Bütün ekranlar açık temaya geçer, yazılar rahat okunur; yeniden açılınca açık tema hatırlanır; ikinci dokunuşta koyu temaya döner |
| K17 | Coin | Coin sayına bak; bir ürünün barkodunu okut, geri dönüp sayıya bak; aynı barkodu yeniden okut | İlkinde "+10 coin kazandınız" yazar ve sayı 10 artar; ikincisinde artmaz |
| K18 | Market | 200 coin birikince Market'ten Okyanus'u al ve kullan; güneş/ay anahtarına dokun; Profil > "Temalar"da alınmamış bir temaya dokun | Coin 200 azalır; düğme biçimleri ve arka plan değişir, açık ve koyu hâli çalışır; alınmamış tema kilitli görünür ve uygulanmaz |
| K19 | Yazı tipleri | Profil > "Yazı tipleri"nde Atkinson'a dokun; Market'ten 100 coine Daktilo'yu al ve kullan; Ana sayfa, Geçmiş ve bir Sonuç sayfasına bak; uygulamayı kapatıp aç | Yazılar bütün ekranlarda değişir, taşma ya da eksik harf (ğ, ş, İ, ı) olmaz; seçim hatırlanır; alınmamış yazı tipi kilitlidir |
| K20 | Market sesleri | Profil > "Sesli okuma"da Robot'a dokun; Market'te Robot (Türkçe) portresine dokunup dinle, 300 coine al ve kullan; bir sonuçta "Sesli oku"ya dokun | Alınmadan önce kilitlidir ama Market'te dinlenir; alınınca sonucu Robot okur, portresi konuşur; öteki dildeki Robot kilitli kalır |
| K21 | Tanıtım | Yeni bir hesap aç; tanıtımda "Gluten"i seçip sonuna kadar git; Profil'e bak; çıkış yapıp aynı hesapla yeniden gir; Profil'den "Tanıtımı yeniden izle"ye dokun | Ana sayfada ve Profil'de Gluten seçilidir; yeniden girişte tanıtım açılmaz; Profil'den açılınca Gluten seçili gelir |
| K22 | Google ile giriş | Geliştiricinin imzasıyla derlenmiş sürümde "Google ile devam et"e dokunup bir hesap seç; ilk girişte kullanıcı adını yazıp onay ver | Ana sayfa açılır. Başka bir bilgisayarda derlenen sürümde Google imzayı tanımadığı için giriş tamamlanmaz; e-posta ile giriş (K1) her sürümde çalışır |

Emülatörde deneme: K3 ve K13 için `docs/ornekler/ornek_etiket.png` galeriden seçilebilir; K4 için `docs/ornekler/ornek_barkod.png` ekrandan ya da çıktıdan kameraya gösterilebilir.

## 8. Açık sorular ve varsayımlar

- Etiketteki yazıyı okuyan ve İngilizce metni çeviren kısımlar hazır paketlerden gelir ve telefonun içinde çalışan eğitilmiş modeller kullanır. Bunlar "yapay zeka yok" ifadesine aykırı sayılmaz (karar: 26.12.2026): yalnız metin üretirler, ürünün uygun olup olmadığına her zaman sözlük ve kurallar karar verir.
- Sonraki sürümlerde yabancı diller ve yurt dışı ürünleri eklenecek; bu yüzden ekran metinleri ve sözlük, başka dil eklenebilecek şekilde hazırlanacak.
- Kural tabanlı sonuç yeterince iyi çıkmazsa, kullanıcı bilgisi ile ürün bilgisini karşılaştırıp daha samimi açıklama yazan bir yapay zeka modeli eklenebilir. Eklenirse bu belge güncellenir, değişiklik günlüğüne yazılır ve öğretim elemanına bildirilir; yapay zekanın sözlüğün verdiği uyarıyı gizlememesi varsayılmıştır.
- Kullanıcı adı yalnız ekranda görünen addır; giriş e-postayla yapılır, bu yüzden iki hesap aynı kullanıcı adını seçebilir (varsayım). Baş ve sondaki boşluklar silinir, 3-30 karakter olmalıdır; şifre en az 6 karakter olmalıdır (varsayım).
- 1.12 öncesi telefonda açılmış deneme hesapları yeni sisteme taşınmaz (varsayım).
- Firebase verileri yurt dışında işler. Uygulama gerçek kullanıcılara açılmadan önce Google ile KVKK standart sözleşmesinin imzalanması ve 5 iş günü içinde KVKK Kurumu'na bildirilmesi gerekir; bu, uygulama dışında yapılacak bir iştir.
- Koşer seçeneği yok: koşer uygunluğu içindekiler listesinden anlaşılamaz, sertifika gerekir.
- Palm yağında türü yazmayan "bitkisel yağ", kafeinde kakao ve türü yazmayan çay sarı gösterilir (varsayım).
- Open Food Facts'te Türkiye ürünlerinin bir kısmı yok ya da eksik olabilir; bu durumda kullanıcı etiket taramasına yönlendirilir.

## 9. Değişiklik günlüğü

| Sürüm | Tarih | Ne değişti? | Neden? |

| 1.0 | 10.12.2026 | İlk sürüm | - |
| 1.1 | 16.12.2026 | Ana ekran alt sekme çubuklu yapıya geçti; Profil ve Geçmiş sekme oldu; Çıkış üst şeridin solunda; Profil'de Kaydet bildirim gösterir; hesap kuralları netleşti | Kullanıcı tercihi, daha modern gezinme |
| 1.2 | 21.12.2026 | Etiket tarama uygulama içi kamerayla yapılır (camera paketi eklendi; image_picker yalnızca galeri için); "İçindekiler" başlığı yoksa analiz yapılmaz, varsa yalnızca o bölüm değerlendirilir | Telefonda alakasız yazılar yanlışlıkla yeşil çıkıyordu; kullanıcı arayüze uygun kamera istedi |
| 1.3 | 22.12.2026 | "… içermez" beyanları cümle olarak analiz edilir ve kırmızı yapmaz; Sonuç ekranında "Etikete göre içermiyor" listesi eklendi | "Domuz kaynaklı bileşen içermez" yazan paket yanlışlıkla kırmızıydı |
| 1.4 | 22.12.2026 | Oturum hatırlanır (Çıkış'a kadar şifre sorulmaz); etiketteki İngilizce "içermez" beyanları ve yaygın alerjen adları tanınır | "Doesn't contain any pork derivatives" yazan paket yanlışlıkla uygun değil çıkıyordu; kullanıcı her açılışta şifre girmek istemedi |
| 1.5 | 23.12.2026 | Barkod okutma Open Food Facts ile çalışır; İngilizce metin cihaz içinde Türkçeye de çevrilir (google_mlkit_translation paketi); barkodda yeşil kuralı ve sonuç notları netleşti | Örnek üründe yalnız İngilizce içindekiler var; kullanıcı Google ML Kit çevirisini seçti |
| 1.6 | 23.12.2026 | Barkodda internet yokken ayrı uyarı penceresi (internet açın / etiketi tarayın, "Tekrar dene"); uyarı pencerelerinin görünümü yenilendi | Kullanıcı internetin olmadığını açıkça görmek istedi |
| 1.7 | 23.12.2026 | Etiket kamerası 3 kare çeker ve birleştirir; yuvarlak paket kipi, fener, odak, yakınlaştırma; bozuk okunan başlık ve alerjen kelimeleri tanınır | Kavisli içecek şişelerinde harfler karışıyor, "İçindekiler" bulunamıyordu |
| 1.8 | 23.12.2026 | Geçmişte kayıt silinebilir (yana kaydırma, onaylı "Tümünü sil"); gösterilen sonuç olduğu gibi saklanır, fotoğraf ve okunan metin saklanmaz | Kullanıcı kendi geçmişini silebilmek istedi; gereksiz veri tutulmaz (KVKK) |
| 1.9 | 23.12.2026 | Telefon yedeklemesi kapatıldı; başlığı okunamayan karedeki alerjen sarı olur; doğrulanamayan etiket metni yeşil olmaz; 5 harfli alerjen adlarında tek harf hatası tanınır | Sağlık bilgisi telefondan kopyalanmasın (KVKK); bozuk okumalar yanlışlıkla yeşil çıkabiliyordu |
| 1.10 | 23.12.2026 | Adı olmayan taramada ürün adı sorulur; geçmişten silinen kayıt telefondaki "silinenler" tablosunda saklanır | Kullanıcı geçmişte ürünü adıyla tanımak ve silinen kayıtların veritabanında kalmasını istedi |
| 1.11 | 23.12.2026 | Görünüm "Mor Gece" oldu: koyu mor zemin, hareketli mor ışıklar, büyük yuvarlak tarama düğmesi, sonuçta çizilen halka; Ana sayfada seçili hassasiyetler ve son iki tarama. Telefonda animasyonlar kapalıysa hareket durur | Kullanıcı üç tasarım örneği arasından seçti |
| 1.12 | 23.12.2026 | Hesaplar Firebase'e taşındı: e-posta ve Google ile giriş, e-posta doğrulama, şifre sıfırlama; profil ve geçmiş hesaba eşitlenir (Cloud Firestore); aydınlatma metni, açık rıza ve hesap silme eklendi. sqflite, path ve crypto paketleri kaldırıldı | Kullanıcı verilerin telefonda değil hesapta durmasını ve bilinen giriş yöntemlerini istedi; yayımlamaya hazırlık |
| 1.13 | 23.12.2026 | E-posta doğrulama ekranına vurgulu spam uyarısı eklendi; gönderim hatası ekranda gösterilir | Denemede doğrulama e-postası spam klasörüne düştü; kullanıcı e-postayı bulamıyordu |
| 1.14 | 23.12.2026 | Geçmişe arama, filtre, ad düzenleme ve "Güvenli ürünlerim" eklendi; titreşim; kayda tarama anındaki hassasiyetler ve barkod yazılır, güncelliğini yitiren yeşil sonuç uyarıyla gösterilir | Kullanıcı ürünlerini kolay bulmak istedi; profil değişince eski yeşil sonuç yanıltıcıydı |
| 1.15 | 23.12.2026 | Hassasiyetler 28'e çıktı ve kategorilere ayrıldı; süt ile laktoz, balık ile kabuklular ve yumuşakçalar, hardal ile kereviz ayrıldı; "Kendi yasaklı maddelerim" eklendi; koşer listeden çıkarıldı | Kullanıcı daha geniş liste ve kendi maddelerini istedi; laktozsuz süt yanlışlıkla kırmızı çıkıyordu |
| 1.16 | 23.12.2026 | İstatistik sekmesi ve Ana sayfada sonuç sayıları kutusu eklendi; tarama kaydına uyarı veren hassasiyetler yazılır | Kullanıcı kaç ürünün yeşil, sarı ve kırmızı çıktığını ve en çok neyin uyardığını görmek istedi |
| 1.17 | 23.12.2026 | Etiket kamerasına "Galeri" düğmesi ve fotoğraf kırpma ekranı eklendi (image_picker paketi) | Kullanıcı elindeki fotoğrafı da taramak ve fotoğrafta etiket küçük kaldığında yalnız o bölümü seçmek istedi |
| 1.18 | 23.12.2026 | Sonuç sesli okunur: altı hazır ses (Türkçe, İngilizce, Almanca; kadın ve erkek), portreli "Sesli okuma" ekranı ve otomatik okuma ayarı (audioplayers ve shared_preferences paketleri; flutter_tts'den vazgeçildi) | Kullanıcı sonucu dinleyebilmek ve hazır gelen, farklı dillerde kadın ve erkek sesler arasından seçebilmek istedi |
| 1.19 | 24.12.2026 | Sonuç resimli kart olarak paylaşılır; önizleme ve gizlilik uyarısı; "Sesli oku" düğmesi durum başlığının altına alındı (share_plus paketi) | Kullanıcı sonucu başkalarına gönderebilmek, sesli okumayı da uyarı listesinden önce görmek istedi |
| 1.20 | 25.12.2026 | Ana sayfada büyük yuvarlak düğme barkod okutur, alttaki uzun düğme etiket tarar (yerleri değişti) | Kullanıcı barkod okutmanın öne çıkmasını istedi |
| 1.21 | 25.12.2026 | Açık tema ve Ana sayfada güneş/ay anahtarı; düzen aynı, renkler "Canlı Bento" önerisinden | Kullanıcı mevcut görünümü koyu tema olarak tutup yanına açık tema istedi |
| 1.22 | 25.12.2026 | Coin (tarama başına 10), Market sekmesi, dört yeni tema ve Profil'de "Temalar" | Kullanıcı taradıkça ödül, coinle alınan ve yalnız renk değil biçim de değiştiren temalar istedi |
| 1.23 | 25.12.2026 | Yazı tipleri: Atkinson ücretsiz, Nunito, Comfortaa, Lora ve Caveat markette; Profil'de "Yazı tipleri" | Kullanıcı coinle farklı yazı tipleri de alınabilsin istedi |
| 1.24 | 25.12.2026 | Nunito ve Comfortaa çıktı; Tombul, Daktilo, Piksel ve Uzay eklendi, adlar Türkçe | Kullanıcı birbirine çok benzemeyen, farklı tarzda yazı tipleri istedi |
| 1.25 | 25.12.2026 | Üç dilde Robot ve Peri sesleri markette; mevcut altı ses ücretsiz kaldı | Kullanıcı insan seslerinin açık kalmasını, eğlenceli seslerin coinle alınmasını istedi |
| 1.26 | 25.12.2026 | On iki ses de yeniden tasarlandı: daha karakteristik insan sesleri, gerçek Robot ve Peri karakterleri | Kullanıcı eski sesleri vasat, efektli Robot ve Peri'yi kötü buldu; yenilerini dinleyip seçti |
| 1.27 | 26.12.2026 | Barkodlu üründe önce Türkçe ad alınır; Kiril gibi başka alfabeyle yazılmış ad kaydedilmez | Eti Karam geçmişe Bulgarca adıyla ("Ети Карам") kaydedildi |
| 1.28 | 26.12.2026 | Bozuk Open Food Facts kayıtları düzeltilerek okunur; besin değerleri tablosu, Azerbaycanca metin ve karışık dilli kısa metin yeşil sonuç vermez; Türkçe alerjen etiketleri tanınır | Bulgarca ad sorunundan sonra gerçek Türkiye kayıtları tarandı; benzer hatalar ve yanlış yeşiller bulundu |
| 1.29 | 26.12.2026 | Hesap tamamlanınca dört sayfalık tanıtım açılır ve hassasiyetler orada seçilir; Profil'e "Tanıtımı yeniden izle" eklendi | Yeni kullanıcı hassasiyet seçmeden tarama yapabiliyordu; kullanıcı kurulumlu tanıtımı seçti |
| 1.30 | 26.12.2026 | Uygulamanın telefondaki adı "Okibi" oldu; ikon açık zeminde mor "O" ve yeşil yaprak | Telefonda Flutter'ın hazır logosu ve küçük harfli "okibi" görünüyordu; kullanıcı ikonu on seçenek arasından seçti |
| 1.31 | 26.12.2026 | Teslim sürümü: Google ile giriş K1'den ayrılıp K22 oldu; "Vakit kalırsa" listesi v1.0 ile karşılaştırılıp güncellendi; örnek etiket ve barkod eklendi | Google girişi yalnız kayıtlı imzayla çalışır, bu koşul K1'de yazmıyordu; teslim kılavuzuna göre son hâl |
| 1.32 | 26.12.2026 | iOS projesine eksik ayarlar ve etiket okuma modeli eklendi; cihazda çalışan otomatik test eklendi, Android emülatörü ve iPhone simülatöründe geçti; yazı okuma ve çevirinin yapay zeka sayılmadığı 8. bölüme yazıldı | iPhone'da etiket okuma bu dosyalar olmadan çalışmazdı; 8. bölümdeki soru karara bağlandı |
| 2.0 | 30.12.2026 | Teslim sürümü. Özelliklerde değişiklik yok, içerik 1.32 ile aynı | v1.0'dan bu yana hesapların Firebase'e taşınması gibi büyük değişiklikler oldu; teslimde tek bir ana sürüm numarası kullanılıyor |

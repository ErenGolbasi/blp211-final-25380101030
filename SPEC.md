# SPEC.md – Final Projesi Spesifikasyonu

BLP211 Mobil Programlama · Final Projesi


| Ad Soyad | Eren Gölbaşı |
| Öğrenci No | 25380101030 |
| Uygulamanın adı | Okibi |
| Sürüm | 1.11 |
| Tarih | 23.12.2026 |

## 1. Uygulamanın özeti

Okibi, paketli gıdaların içindekiler listesini kendi alerji ve diyet hassasiyetlerine göre kontrol etmek isteyen kişiler içindir. Kullanıcı hassasiyetlerini profiline seçer, ürünün barkodunu okutur ya da etiketin fotoğrafını çeker. Uygulama içindekiler metnini hazır bir sözlükle karşılaştırır, ürünü yeşil, sarı veya kırmızı olarak gösterir ve nedenini sade Türkçeyle açıklar. Böylece küçük puntolu etiketleri ve E kodlarını anlamakta zorlananlar, ürünün kendilerine uygun olup olmadığını saniyeler içinde görür.

## 2. Kapsam

### 2.1 Zorunlu özellikler

1. Kullanıcı, kullanıcı adı ve şifreyle telefonda hesap açıp giriş yapar; her hesabın kendi profili ve geçmişi vardır.
2. Kullanıcı profilinde 15 hassasiyet seçeneği arasından istediklerini işaretleyip kaydeder.
3. Kullanıcı kamerayla etiket fotoğrafı çeker; uygulama yazıyı okuyup sözlükle eşleştirir, ürünü yeşil/sarı/kırmızı gösterir ve riskli maddelerin nedenini yazar.
4. Kullanıcı barkod okutunca ürünün içindekiler bilgisi Open Food Facts'ten alınıp aynı şekilde değerlendirilir; ürün bulunamazsa etiket taramasına yönlendirilir.
5. Yapılan her tarama o hesabın geçmiş listesine kaydedilir ve uygulama kapatılıp açılsa da durur.

### 2.2 Vakit kalırsa

- Kayıtlı fotoğrafı galeriden seçerek tarama
- Sonuç açıklamasının sesli okunması
- Hesap ve geçmişin kendi sunucumuza/bulutumuza yedeklenmesi

### 2.3 Kapsam dışı

- Bu sürümde yapay zeka ve tahmin yok; sonuç yalnızca sözlük ve kural eşleştirmesiyle bulunur.
- Yurt dışı ürünleri yok; yalnızca Türkiye'de satılan ürünler ve Türkçe etiketler desteklenir. Bu etiketlerdeki İngilizce "içermez" beyanları ve yaygın alerjen adları sözlükle tanınıp Türkçe karşılığıyla gösterilir; etiket taramasında tam metin çevirisi yapılmaz. Yalnız barkodla gelen İngilizce içindekiler metni, ek kontrol için telefonun içinde Türkçeye de çevrilir (bkz. 6).
- Tıbbi tavsiye ve teşhis yok; uygulama sadece bilgilendirir.
- Bildirim ve hatırlatma yok.
- Okunan etiket metni elle düzeltilmez.
- Aile profili yok; bunun yerine her aile üyesi kendi hesabını açar.

## 3. Ekranlar ve akış

| Ekran | Üzerinde ne var? | Buradan nereye gidilir? |


| Giriş | Kullanıcı adı ve şifre kutuları, "Giriş yap" ve "Hesap oluştur" düğmeleri | Ana kabuk (Ana sayfa sekmesi), Hesap oluştur |
| Hesap oluştur | Kullanıcı adı, şifre, şifre tekrar kutuları, "Kaydet" düğmesi | Giriş |
| Ana kabuk | Alt sekme çubuğu (Ana sayfa, Geçmiş, Profil); üst şeritte solda "Çıkış" | Sekmeler arası geçiş, Giriş (Çıkış) |
| Ana sayfa (sekme) | Karşılama, seçili hassasiyetler (en çok dört tanesi ve kalan sayısı), büyük yuvarlak "Etiket tara" düğmesi, "Barkod okut" düğmesi, son iki tarama ("Son taramalar"; dokununca Sonuç) | Etiket kamerası, Barkod okuma |
| Etiket kamerası | Sekmelerin üstünde tam ekran açılır; uygulama içi canlı kamera görüntüsü, yol gösteren çerçeve, "Yalnızca \"İçindekiler\" yazan bölümü çerçeveye alın" uyarısı, deklanşör düğmesi (tek dokunuşla arka arkaya 3 kare), fener, dokunarak odaklama, iki parmakla yakınlaştırma, "Yuvarlak paket" seçeneği (kenar çizgileri; kare ayrıca düzleştirilip okunur) | Sonuç; "İçindekiler" bulunamazsa uyarı ("Tekrar çek" / "Kapat"); geri ile Ana sayfa |
| Profil (sekme) | 15 hassasiyetin işaretlenebilir listesi, "Kaydet" düğmesi; Kaydet'e dokununca "Kaydedildi" bildirimi çıkar ve kullanıcı sekmede kalır | Diğer sekmeler |
| Barkod okuma | Sekmelerin üstünde tam ekran açılır; kamera görüntüsü, barkod çerçevesi, "Barkodu çerçeveye alın" yazısı; barkod okununca "Ürün aranıyor…" bekleme ekranı (dil paketi inerken bunu da yazar) | Sonuç; ürün bulunamazsa Ana kabuk ve "Ürün bulunamadı, etiketi fotoğraflayın" penceresi ("Kapat" / "Etiketi çek"); geri ile Ana sayfa |
| Sonuç | Sekmelerin üstünde tam ekran açılır; renkli durum, riskli maddeler ve nedenleri, etiketin "içermez" dediği maddeler ("Etikete göre içermiyor" başlığı altında), "Ambalajı kendiniz de kontrol edin" uyarısı; barkod sonucunda ayrıca kaynak notları ve çeviri kullanıldıysa çeviri notu; adı olmayan yeni taramada (etiket ya da adsız barkod) "Ürünün adı ne?" penceresi açılır (Kaydet / Atla), bilinen ürün adı üstte yazar | Geri ile önceki ekran (Ana sayfa veya Geçmiş) |
| Geçmiş (sekme) | Tarama satırları (renk, ürün adı; ad yoksa barkodda "Barkodlu ürün", etikette "Etiket fotoğrafı", tarih-saat, barkod/etiket simgesi), en yeni üstte; satır yana kaydırılınca o kayıt silinir; üstte "Tümünü sil" (onay penceresiyle); silinen kayıt listeden kalkar, telefonun veritabanında ayrı bir "silinenler" tablosunda saklanır; kayıt yoksa "Henüz tarama yok" | Sonuç |

Açılışta önceki oturum açık kaldıysa Giriş atlanır ve Ana kabuk açılır; "Çıkış" oturumu kapatır. Telefonda yalnızca hesabın numarası saklanır, şifre saklanmaz.

Akış: Giriş ↔ Hesap oluştur; Giriş → Ana kabuk; Ana kabuk içinde Ana sayfa | Geçmiş | Profil sekmeleri arasında alt çubukla geçilir; Ana sayfa → (Etiket tara | Barkod okuma) → Sonuç → geri → Ana sayfa; Geçmiş → Sonuç → geri → Geçmiş; Çıkış (üst şeritte solda) → Giriş

## 4. Kullanıcı senaryoları

1. Kullanıcı "Hesap oluştur"a dokunup kullanıcı adı ve şifre girer; hesap kaydolur ve giriş ekranına dönülür.
2. Kullanıcı yanlış şifreyle girmeye çalışır; giriş yapılmaz ve "Kullanıcı adı veya şifre hatalı" uyarısı görünür.
3. Kullanıcı profilinde "Gluten" ve "Vegan"ı işaretleyip kaydeder; seçimler uygulama yeniden açıldığında da işaretli gelir.
4. Kullanıcı içinde buğday unu yazan bir etiketin fotoğrafını çeker; sonuç kırmızı olur ve "buğday unu: gluten içerir" yazar.
5. Kullanıcı "eser miktarda süt içerebilir" yazan bir etiketi tarar; sütten kaçınıyorsa sonuç sarı olur.
6. Kullanıcı bir barkod okutur; ürün bulunursa içindekiler değerlendirilir, bulunamazsa "Ürün bulunamadı, etiketi fotoğraflayın" yazar.
7. Kullanıcı Geçmiş'ten eski bir kayda dokunur; o taramanın sonucu yeniden açılır.
8. Kullanıcı başka bir hesapla giriş yapar; ilk hesabın profilini ve geçmişini görmez.

## 5. Veri

| Bilgi | Alanları |

| Kullanıcı | kullanıcı adı, şifre özeti |
| Profil | hesap, seçili hassasiyetler |
| Tarama kaydı | hesap, tarih, kaynak (etiket/barkod), ürün adı (barkoddan ya da kullanıcıdan), durum (yeşil/sarı/kırmızı), riskli maddeler ve nedenleri, etiketin "içermiyor" beyanları, kaynak ve çeviri notları |
| Silinen tarama | tarama kaydının alanları, silinme zamanı; ekranda gösterilmez, yalnız telefonda durur |
| Sözlük (uygulamayla gelir) | hassasiyet adı, anahtar kelimeler ve E kodları, açıklama |

Veri nerede durur? Cihazda kalıcı; hesaplar, profiller ve geçmiş uygulama kapanınca silinmemeli ve sunucu olmadığı için telefondaki yerel veritabanında tutulmalıdır. Barkod sonucu internetten anlık gelir, kaydedilen sadece tarama sonucudur.

Başlangıçtaki 15 hassasiyet: gluten, laktoz, yumurta, yer fıstığı, ağaç kuruyemişleri, soya, susam, balık ve kabuklu deniz ürünleri, hardal ve kereviz, sülfit, vegan, vejetaryen, helal, azo boyalar, MSG.

## 6. Kısıtlar ve kurallar

- Flutter ile tek kod tabanı olarak yazılacak; hem Android hem iOS telefonlarda çalışacak. Test Android emülatör ve gerçek Android telefonda yapılacak; iOS testi Mac ve iPhone/simülatör imkânı olursa yapılacak.
- Kullanılacak ek paketler: sqflite ve path (hesap, profil ve geçmişi telefonda kalıcı tutmak), camera (uygulama içi etiket kamerası), image_picker (vakit kalırsa galeriden fotoğraf seçmek), google_mlkit_text_recognition (fotoğraftaki yazıyı okumak; cihaz içinde çalışır), mobile_scanner (barkod okumak), http (Open Food Facts sorgusu), google_mlkit_translation (barkodla gelen İngilizce metni cihaz içinde Türkçeye çevirmek), crypto (şifreyi düz yazı yerine özet olarak saklamak). Vakit kalırsa flutter_tts (sesli okuma).
- Bu belgede yazmayan özellik eklenmeyecek.
- Değişken ve sınıf adlarının dili: İngilizce.
- Renk kuralı: kırmızı = hassasiyetle kesin eşleşme; sarı = "içerebilir" ifadesi, şüpheli madde ya da okunamayan metin; yeşil = eşleşme yok. Aynı metin her zaman aynı sonucu verir.
- İngilizce beyanlar ("does not contain", "contains no", "free from", "… free") kırmızı yapmaz, "may contain" sarıdır. Yalnızca bilinen İngilizce kelimeler değerlendirilir.
- "… içermez" beyanları kırmızı yapmaz; emin olunamazsa beyan sayılmaz. Beyan yalnızca uygulamanın tanıdığı kelimeler için algılanır. Aynı madde listede ayrıca gerçek içerik olarak geçiyorsa yine kırmızı olur. Listelenen beyan üreticinindir, uygulama doğrulamaz; listenin gösterilmesi rengi değiştirmez.
- Etiket fotoğrafında "İçindekiler" başlığı (OCR hatalarına toleranslı) bulunamazsa analiz yapılmaz ve renk gösterilmez; kullanıcıya yalnızca o bölümü çekmesi söylenir. Bulunursa yalnızca başlıktan sonraki metin değerlendirilir. Barkod (Open Food Facts) metni bu kurala tabi değildir.
- Başlık ve alerjen kelimeleri OCR hatalarına toleranslı aranır: bozuk okunan (bir harfi yanlış ya da satır sonunda yarım) alerjen kırmızı değil sarı "yazı net okunamadı" uyarısı verir. Karelerden birinde görülen alerjen sonuca girer.
- "İçindekiler" başlığı en az bir karede okunduysa, başlığı okunamayan karelerde görülen alerjen de atılmaz: sarı "yazı net okunamadı" olur. O karelerden "içermez" beyanı alınmaz.
- Etiket taramasında okunan bölümde sık içindekiler kelimelerinden (şeker, tuz, su, unu, yağ, süt gibi) hiçbiri tam olarak geçmiyorsa sonuç yeşil olmaz ve "İçindekiler metni doğrulanamadı; etiketi yeniden çekin." yazılır.
- Bozuk okuma toleransı 5 harfli kelimelerde yalnız tek harf yanlışsa çalışır (susan → susam); 3-4 harfli kelimeler (süt, soya, arpa gibi) bozuk okunursa tanınmaz.
- İnternet yalnızca barkod sorgusu ve çeviri dil paketinin bir kez indirilmesi (yaklaşık 30 MB, mobil veride de; ekranda yazar) için kullanılır; diğer her şey çevrimdışı çalışır. Çevrilen metin telefondan dışarı gönderilmez.
- Open Food Facts sorgusunda uygulamayı tanıtan bir User-Agent (`Okibi/1.0`) gönderilecek; iletişim adresi koda yazılmaz, istenirse derlerken verilir. Sorgu en fazla 8 saniye bekler.
- Barkod değerlendirmesi: Türkçe metin ve İngilizce metin sözlükle analiz edilir; İngilizce metin ayrıca Türkçeye çevrilip yeniden analiz edilir (çeviri yalnız bulgu ekler, silmez). Open Food Facts alerjen etiketleri kesin bulgu, "içerebilir" etiketleri eser bulgusu sayılır.
- Barkodda yeşil yalnızca Türkçe ya da İngilizce metin doğrulandıysa ve bütün kontroller temizse verilir. Çeviri yapılamazsa (60 saniye dolarsa da), metin yalnız başka bir dildeyse ya da hiç metin yoksa sonuç en fazla sarı olur ve nedeni yazılır. Ne metin ne alerjen etiketi varsa ürün bulunamadı sayılır.
- Barkodda Türkçe ya da İngilizce metinde sık içindekiler kelimelerinden (şeker, tuz, su, sugar, salt gibi) hiçbiri geçmiyorsa metin doğrulanmamış sayılır, sonuç yeşil olmaz ve nedeni yazılır.
- Open Food Facts'te tanınmayan bir alerjen ya da "içerebilir" etiketi varsa sonuç yeşil olmaz ve nedeni yazılır.
- Barkod sonucunda "Kaynak: Open Food Facts" ve "Bu bilgileri gönüllüler girer." yazılır; çeviri kullanıldıysa Google çevirisi atfı da gösterilir.

## 7. Kabul ölçütleri

| No | Özellik | Adım | Beklenen sonuç |

| K1 | Hesap | "Hesap oluştur"da kullanıcı adı "test1", şifre "Test1234" ile kaydet; önce yanlış şifreyle, sonra doğru şifreyle giriş yap | Yanlış şifrede hata uyarısı çıkar; doğrusunda Ana sayfa açılır |
| K2 | Profil | Profil'de "Gluten" ve "Vegan"ı işaretle, "Kaydet"e dokun; uygulamayı tamamen kapat, aç (oturum hatırlanır, şifre sorulmaz), Profil'e gir | İki seçenek de işaretli durur |
| K3 | Etiket tarama | "Etiket tara"ya dokun; içindekilerinde "buğday unu" yazan bir ürünün etiketini çek | Sonuç kırmızı olur; "buğday unu" ve gluten nedeni görünür |
| K4 | Barkod | "Barkod okut"a dokun; Open Food Facts'te kayıtlı bir ürünün barkodunu (örn. 8690504158912) okut | Ürünün içindekileri değerlendirilir ve sonuç rengi görünür |
| K5 | Barkod bulunamadı | İnterneti kapat, "Barkod okut"a dokun, herhangi bir barkod okut | "Ürün bulunamadı, etiketi fotoğraflayın" yazar (internet yoksa "İnternet erişimi yok" başlığı, "Tekrar dene" ve "Etiketi çek" düğmeleriyle), uygulama kapanmaz |
| K6 | Geçmiş | K3'ten sonra Geçmiş sekmesine gir; uygulamayı kapatıp aç, yeniden bak, kayda dokun | Kayıt listede durur; dokununca K3'teki sonuç aynen açılır |

## 8. Açık sorular ve varsayımlar

- Etiket fotoğrafındaki yazıyı okuyan kısım hazır bir paketten gelir ve cihaz içinde çalışan eğitilmiş bir model kullanır. "Yapay zeka yok" ifadesi yalnızca ürünün uygun olup olmadığına karar veren kısım için geçerlidir; bu kısım sözlük ve kurallarla çalışır. Bu ayrımın kabul edilip edilmeyeceği öğretim elemanına sorulacak.
- Çeviri de (OCR gibi) cihazda çalışan eğitilmiş bir modeldir. Sonuca yalnızca sözlüğün tanıyabileceği metin üretir, kararı yine sözlük ve kurallar verir. Bunun da kabul edilip edilmeyeceği öğretim elemanına OCR ile birlikte sorulacak.
- Sonraki sürümlerde yabancı diller ve yurt dışı ürünleri eklenecek; bu yüzden ekran metinleri ve sözlük, başka dil eklenebilecek şekilde hazırlanacak.
- Kural tabanlı sonuç yeterince iyi çıkmazsa, kullanıcı bilgisi ile ürün bilgisini karşılaştırıp daha samimi açıklama yazan bir yapay zeka modeli eklenebilir. Eklenirse bu belge güncellenir, değişiklik günlüğüne yazılır ve öğretim elemanına bildirilir; yapay zekanın sözlüğün verdiği uyarıyı gizlememesi varsayılmıştır.
- Sunucu olmadığı için şifresini unutan kullanıcının hesabı sıfırlanamaz; aynı kullanıcı adıyla ikinci hesap açılamaz (varsayım).
- Kullanıcı adı büyük/küçük harfe duyarsızdır (Türkçe kurala göre), baş ve sondaki boşluklar silinir, en az 3 karakter olmalıdır; şifre en az 6 karakter olmalıdır (varsayım).
- Seçilen diğer hassasiyetler (lupin, mısır şurubu, palm yağı, kafein, nitrit, mayalar, kakao, mantar, koşer, pesketaryen ve diğerleri) sonraki sürümde eklenecek; sözlük buna açık tutulacak.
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

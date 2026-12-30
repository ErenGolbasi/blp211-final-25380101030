# Okibi – Proje Planı

BLP211 Mobil Programlama · Final Projesi · Eren Gölbaşı · 25380101030
Plan tarihi: 10.12.2026 · Süre: en fazla 3 hafta (hedef bitiş: 31.12.2026)

Bu plan, `Downloads\SPEC.md` (sürüm 1.0) belgesine birebir dayanır. SPEC'te yazmayan hiçbir özellik eklenmez. Her adımın bir numarası var; "Adım 4'ü yapalım" demeniz yeterli.

---

## 1. Projenin tek paragraf özeti

Okibi, kullanıcının seçtiği 15 alerji/diyet hassasiyetine göre paketli gıdaları kontrol eden bir Flutter uygulamasıdır. Kullanıcı telefonda yerel bir hesap açar, profilinde hassasiyetlerini seçer, sonra ya etiketin fotoğrafını çeker (yazı cihazda OCR ile okunur) ya da barkodu okutur (içindekiler Open Food Facts'ten gelir). Okunan metin, uygulamanın içindeki Türkçe sözlükle kurallara göre karşılaştırılır; sonuç yeşil / sarı / kırmızı olarak ve nedenleriyle gösterilir, o hesabın geçmişine kaydedilir. Karar veren kısımda yapay zeka yoktur.

---

## 2. Bilgisayarınızın durumu (benim kontrol ettiklerim)

| Bileşen | Durum | Yapılacak |
|---|---|---|
| Flutter 3.47.7 / Dart 3.13.5 (stable) | Kurulu, `C:\flutter` | Yok (güncelleme şart değil) |
| VS Code + Dart/Flutter eklentileri | Kurulu | Yok |
| Android Studio + Android SDK 36 | Kurulu | **cmdline-tools eksik**, kurulacak |
| Android lisansları | Kabul edilmemiş görünüyor | `flutter doctor --android-licenses` |
| Emülatörler | Pixel_6a, Small_Phone hazır | Açılıp açılmadığı denenecek |
| Java | Sistemde Java 27 var | Flutter'ın Android Studio'nun kendi JDK'sını kullandığından emin olacağız (Java 27, Android derleyicisi için çok yeni olabilir) |
| Git | Kurulu | **Ad ve e-posta ayarı yok**, ayarlanacak |
| GitHub | Hesap: github.com/ErenGolbasi | Bilgisayarı GitHub'a bağlayacağız |
| İnternet erişimi | `flutter doctor` github.com ve maven.google.com'a ulaşamadı | Sizin terminalinizde tekrar bakacağız; benim ortamımdan kaynaklı olabilir. Paket indirmek için bu adresler şart |
| Visual Studio (C++) | Eksik | **Gerekmiyor**, Windows masaüstü uygulaması yapmıyoruz |
| Donanım | i5-12450H, 32 GB RAM, C:'de 194 GB boş | Fazlasıyla yeterli |
| Mac / iPhone | Yok | iOS için kod ve izin metinleri yazılır, iOS testi yapılmaz (SPEC 6. madde ile uyumlu) |

---

## 3. Sizin verdiğiniz kararlar

- **Proje klasörü:** `C:\projeler\okibi`
- **Test:** Gerçek Android telefon (Android 12+) + emülatör
- **Çalışma şekli:** Kodu ben yazarım, her adımı yeni başlayan seviyesinde Türkçe açıklarım; siz çalıştırıp anladığınızı onaylarsınız.
- **Teslim:** GitHub deposu + APK + canlı demo ve sunum (üçü de hazırlanacak)
- **OCR:** Devam ediyoruz. Hocaya sorulmadı; SPEC 8. bölümde açık soru olarak duruyor.
- **Open Food Facts kimliği (User-Agent):** `Okibi/1.0`

---

## 4. Teknik mimari

### 4.1 Akış

```
[Kamera] → [ML Kit OCR, cihazda] ─┐
                                  ├→ [Metin temizleme] → [Kural motoru + sözlük] → [Sonuç] → [Firestore: geçmiş]
[Barkod] → [Open Food Facts API] ─┘                            ↑
                                                       [Kullanıcının profili]
```

Önemli nokta: Etiket ve barkod aynı "kural motoruna" girer. Yani analiz kodunu bir kez yazar, iki yerde kullanırız.

### 4.2 Paketler (SPEC 6. madde ile aynı)

| Paket | Ne için |
|---|---|
| `firebase_core`, `firebase_auth`, `google_sign_in` | E-posta ve Google ile giriş (SPEC 1.12) |
| `cloud_firestore` | Profil ve geçmişi hesapta tutmak, telefonda çevrimdışı kopya |
| `image_picker` | Kamerayla etiket fotoğrafı çekmek (ileride galeri de) |
| `google_mlkit_text_recognition` | Fotoğraftaki yazıyı okumak (cihazda) |
| `mobile_scanner` | Barkod okumak |
| `http` | Open Food Facts sorgusu |
| `audioplayers`, `shared_preferences` | Sesli okuma: hazır ses kayıtlarını çalmak, ses ayarını telefonda tutmak (SPEC 1.18) |
| `share_plus` | Sonuç kartını telefonun paylaşma penceresine vermek (SPEC 1.19) |

**Bilinçli karar:** Durum yönetimi için `provider` paketi kullanmıyoruz, çünkü SPEC'in paket listesinde yok. Bunun yerine Flutter'ın kendi `StatefulWidget` + `setState` yapısını ve basit servis sınıflarını kullanacağız. Bu, yeni başlayan biri için anlaması da en kolay yol. Provider'ı istersek önce SPEC'i güncelleriz.

### 4.3 Klasör yapısı

```
okibi/
├─ SPEC.md
├─ README.md
├─ assets/
│  └─ dictionary/
│     └─ tr.json            ← 28 hassasiyetin sözlüğü (ileride en.json eklenebilir)
├─ lib/
│  ├─ main.dart
│  ├─ app_strings.dart      ← tüm ekran yazıları tek yerde (yabancı dil hazırlığı)
│  ├─ models/               ← User, Sensitivity, ScanResult, Finding
│  ├─ services/
│  │  ├─ database_service.dart
│  │  ├─ auth_service.dart
│  │  ├─ dictionary_service.dart
│  │  ├─ analyzer.dart       ← kural motoru (projenin kalbi)
│  │  ├─ ocr_service.dart
│  │  └─ food_facts_service.dart
│  ├─ screens/              ← 7 ekran
│  └─ widgets/              ← renkli sonuç kartı vb.
└─ test/
   └─ analyzer_test.dart    ← kural motorunun otomatik testleri
```

### 4.4 Veritabanı (SPEC 5. madde)

SPEC 1.12'den beri veriler Cloud Firestore'da, hesaba bağlı durur (önceki sürüm telefondaki SQLite idi):

| Bölüm | Alanlar |
|---|---|
| `users/{uid}` | username, consentVersion, consentAt, sensitivities (liste) |
| `users/{uid}/scans/{id}` | createdAt, source (label/barcode), productName, status, reasons, claims, footnotes |
| `users/{uid}/deleted_scans/{id}` | aynı alanlar + deletedAt; ekranda gösterilmez |

E-posta ve şifre Firestore'da değil, Firebase Authentication'dadır; uygulama şifreyi görmez, saklamaz. `firestore.rules` her kullanıcıyı yalnız kendi bölümüne sokar.

### 4.5 Kural motoru (renk kuralı, SPEC 6. madde)

1. **Metni hazırla:** Türkçeye uygun küçük harfe çevir (İ→i, I→ı), satır sonlarını birleştir, fazla boşlukları sil. "İçindekiler:" kısmı bulunursa ondan sonrasını al.
2. **OCR hatalarına tolerans:** Metnin bir de Türkçe harfsiz hâli çıkarılır ("süt" → "sut") ve sözlük kelimeleri iki hâlde de aranır.
3. **"İçerebilir" cümlelerini ayır:** "eser miktarda", "içerebilir", "bulunabilir" geçen cümledeki eşleşmeler **sarı** sayılır.
4. **Olumsuz ifadeleri ele:** "glutensiz", "gluten içermez", "laktozsuz" gibi ifadeler kırmızı yapmaz.
5. **Eşleştir:** Profilde seçili her hassasiyetin "kesin" kelimeleri ve E kodları aranır (kelime sınırına dikkat ederek; "süt" kelimesi "sütlaç"ta da bulunur ama "sütun"da bulunmamalı).
6. **Renge karar ver:**
   - Kesin eşleşme varsa → **kırmızı**
   - Yoksa "içerebilir" eşleşmesi, şüpheli madde (ör. vegan için E471) varsa veya metin okunamayacak kadar kısaysa → **sarı**
   - Hiçbiri yoksa → **yeşil**
7. Aynı metin her zaman aynı sonucu verir (rastgelelik yok). Bunu otomatik testlerle kanıtlayacağız.

### 4.6 Sözlük (tr.json)

Her hassasiyet için: kimlik, Türkçe ad, kesin kelimeler, E kodları, şüpheli kelimeler, sade açıklama. Örnek kaynaklar: Türk Gıda Kodeksi Etiketleme Yönetmeliği'ndeki 14 alerjen listesi ve E kodu listeleri. Sözlüğü ben ilk taslak olarak hazırlayacağım; **sizin de kaynaklarla bir kez kontrol etmeniz** gerekiyor, çünkü uygulamanın doğruluğu buna bağlı. Sunumda "sözlüğü şu kaynaklardan derledik" diyebilmelisiniz.

15 hassasiyet: gluten, laktoz, yumurta, yer fıstığı, ağaç kuruyemişleri, soya, susam, balık ve kabuklu deniz ürünleri, hardal ve kereviz, sülfit, vegan, vejetaryen, helal, azo boyalar, MSG.

### 4.7 Open Food Facts

- Adres: `https://world.openfoodfacts.org/api/v2/product/{barkod}.json` (yalnızca ihtiyaç duyulan alanlar istenir: ürün adı, Türkçe içindekiler, alerjen ve "içerebilir" etiketleri)
- Türkçe içindekiler yoksa genel içindekiler, o da yoksa "Ürün bulunamadı, etiketi fotoğraflayın".
- İnternet yoksa, zaman aşımı olursa veya ürün yoksa aynı mesaj, uygulama çökmez (K5).
- Sonuç ekranında "Kaynak: Open Food Facts" yazar.

---

## 5. Zaman çizelgesi ve adımlar

Her adımın sonunda: uygulama çalışır, siz denersiniz, bir Git kaydı (commit) atılır.

### Hafta 0 · Hazırlık (10–11 Aralık)

**Adım 0 – Bilgisayarı hazırlama**
- Android Studio'dan cmdline-tools kurulumu, Android lisanslarının kabulü
- Flutter'ın doğru JDK'yı kullanması
- İnternet erişimi kontrolü (github.com, maven.google.com, pub.dev)
- Git ad/e-posta ayarı, GitHub'a bağlanma (giriş işlemini siz yaparsınız)
- Telefonda Geliştirici Seçenekleri + USB hata ayıklama, telefonun `flutter devices`'ta görünmesi
- Emülatörün açılıp açılmadığının denenmesi
- ✅ Bitti sayılır: `flutter doctor` Android satırında hata kalmaz, telefon ve emülatör listede görünür.

**Adım 1 – Projeyi oluşturma**
- `C:\projeler\okibi` içinde Flutter projesi, paket adı `com.erengolbasi.okibi`
- SPEC.md projeye kopyalanır, `.gitignore` kontrol edilir
- GitHub'da `okibi` deposu açılır, ilk kayıt gönderilir
- Sayaç örnek uygulamasının telefonda ve emülatörde çalışması
- 📘 Öğreneceğiniz: Flutter proje yapısı, `pubspec.yaml`, `main.dart`, sıcak yeniden yükleme (hot reload)

### Hafta 1 · Temel (12–18 Aralık)

**Adım 2 – Ekran iskeleti ve gezinme**
- 7 ekranın boş hâlleri, aralarındaki geçişler (SPEC 3. bölümdeki akış)
- `app_strings.dart` ile tüm yazılar tek yerde
- Uygulama teması ve renkleri (yeşil/sarı/kırmızı)
- 📘 Widget, StatelessWidget/StatefulWidget, `Navigator`, `Scaffold`

**Adım 3 – Veritabanı ve hesap sistemi**
- `users` tablosu, kayıt ve giriş, şifre özeti
- Hatalı şifrede "Kullanıcı adı veya şifre hatalı", aynı kullanıcı adına ikinci hesap engeli
- 📘 `async/await`, `Future`, SQL temel komutları, form doğrulama
- ✅ **K1** geçer

**Adım 4 – Profil ekranı**
- 15 hassasiyetin işaretlenebilir listesi, hesap başına kaydetme
- 📘 Liste widget'ları, `CheckboxListTile`, veriyi okuma/yazma
- ✅ **K2** geçer

**Adım 5 – Sözlük ve kural motoru (projenin kalbi)**
- `tr.json` sözlüğünün hazırlanması
- `analyzer.dart` ve otomatik testleri (`flutter test`): buğday unu → kırmızı, "eser miktarda süt içerebilir" → sarı, "glutensiz" → yeşil, kısa/bozuk metin → sarı
- Ekranda geçici bir "metin yapıştır ve analiz et" deneme alanı (yalnızca geliştirme için, teslimde kaldırılır)
- 📘 JSON okuma, model sınıfları, `RegExp`, birim testi

### Hafta 2 · Tarama özellikleri (19–25 Aralık)

**Adım 6 – Etiket tarama (kamera + OCR)**
- Kamera izinleri (Android ve iOS izin metinleri)
- Fotoğraf → ML Kit → metin → kural motoru → Sonuç ekranı
- 📘 Platform izinleri, paketle çalışma, yükleniyor göstergesi
- ✅ **K3** geçer (gerçek telefonda)

**Adım 7 – Sonuç ekranı**
- Renkli durum kartı, riskli maddeler ve nedenleri, "Ambalajı kendiniz de kontrol edin" uyarısı
- 📘 Kendi widget'ını yazma, koşullu arayüz

**Adım 8 – Barkod + Open Food Facts**
- `mobile_scanner` ile barkod okuma, API sorgusu, User-Agent, kaynak gösterimi
- Bulunamadı / internet yok / zaman aşımı durumları
- 📘 HTTP isteği, JSON'dan nesneye dönüşüm, hata yakalama (`try/catch`)
- ✅ **K4** ve **K5** geçer

**Adım 9 – Geçmiş**
- Her taramanın kaydı, hesap bazlı liste, kayda dokununca sonucun aynen açılması
- 📘 Liste + veritabanı sorgusu, tarih biçimlendirme
- ✅ **K6** ve senaryo 8 (başka hesap başkasının geçmişini görmez) geçer

### Hafta 3 · Bitirme ve teslim (26–31 Aralık)

**Adım 10 – Vakit kalırsa** (sırayla, süre yetmezse atlanır, puan kaybı yok)
1. Galeriden fotoğraf seçip kırparak tarama (SPEC 1.17) ✔
2. Sonucu sesli okuma, altı portreli hazır ses (SPEC 1.18) ✔
3. Hesapların ve verilerin Firebase'e taşınması (SPEC 1.12) ✔
4. Geçmiş: arama, filtre, ad düzenleme, Güvenli ürünlerim (SPEC 1.14) ✔
5. Kategorili 28 hassasiyet ve Kendi yasaklı maddelerim (SPEC 1.15) ✔
6. İstatistik sekmesi ve Ana sayfada sonuç sayıları (SPEC 1.16) ✔
7. Sonucu resimli kart olarak paylaşma (SPEC 1.19) ✔
8. Açık tema ve güneş/ay anahtarı (SPEC 1.21) ✔
9. Coin, Market ve kendi biçimleri olan dört tema (SPEC 1.22) ✔
10. Yazı tipleri (SPEC 1.23, 1.24) ✔
11. Market sesleri ve baştan tasarlanan on iki karakter (SPEC 1.25, 1.26) ✔
12. Barkod: okunabilir ürün adı ve bozuk gönüllü kayıtları (SPEC 1.27, 1.28) ✔
13. Kurulumlu tanıtım ekranları (SPEC 1.29) ✔

**Adım 11 – Test ve cilalama**
- K1–K21'in elle denenmesi ve sonuçların bir tabloya yazılması (`docs/KABUL_TESTLERI.md`) ✔
- 10–15 gerçek Türk ürünüyle deneme (bisküvi, çikolata, çorba, sos vb.); yanlış sonuç verenlere göre sözlüğün iyileştirilmesi ✔
- K4 için gerçekten Open Food Facts'te bulunan bir barkodun seçilmesi ve SPEC'te güncellenmesi ✔
- Geliştirme deneme alanının kaldırılması ✔
- Uygulama ikonu ve adı (SPEC 1.30) ✔

**Adım 12 – Teslim paketi**

Teslim Kılavuzu'na göre (son teslim 8 Ocak 2027, 09:30; davet en geç 5 Ocak; 6 Ocak'tan sonra yalnız hata düzeltmesi):
- README (10 başlık), SPEC v2.0, AGENTS.md, AI_GUNLUGU.md, screenshots/ ve .gitignore ✔
- Temiz kopya testi: ayrı klasöre klonlandı, derlendi, emülatörde açıldı (26.12.2026) ✔
- Repo private ve adı `blp211-final-25380101030` ✔
- `ibrahimediz` collaborator daveti gönderildi (30.12.2026) ✔
- Son `git push` ve teslim formu

Yayın ve sunum için (teslimde zorunlu değil):
- **APK:** imzalı sürüm (`flutter build apk --release`), imza anahtarı Git'e konmaz
  - ML Kit için R8 kuralları: `android/app/proguard-rules.pro` içine `-dontwarn com.google.mlkit.vision.text.chinese.**` (ve `.devanagari.**`, `.japanese.**`, `.korean.**`), `buildTypes.release`'te `proguardFiles(...)`. Demo haftasından önce bir deneme release derlemesi yapılır.
- **KVKK:** aydınlatma metni, açık rıza ve hesap silme uygulamada hazır (SPEC 1.12). Gerçek kullanıcılara açmadan önce uygulama dışında: Google ile standart sözleşme + 5 iş günü içinde KVKK Kurumu'na bildirim, metnin bir hukukçuya okutulması
  - Derlerken iletişim adresi verilir: `--dart-define=PRIVACY_CONTACT=…`; adres depoya yazılmaz
  - Google Play "Veri güvenliği" formu ve uygulama dışından hesap silme isteği için bir web adresi gerekir
- **İşyeri e-postası:** doğrulama ve şifre e-postaları şimdilik geliştiricinin kişisel Gmail'inden gider (Firebase → Authentication → Templates → SMTP settings). Yayından önce Okibi'nin kendi alan adı ve "destek" adresi alınır; şu üç yer ona çevrilir:
  - SMTP ayarı ve gönderen adresi (alan adına SPF/DKIM kayıtları eklenir, spam'e düşmeyi en çok bu azaltır)
  - Google giriş penceresindeki destek e-postası (`firebase.auth.json`)
  - Aydınlatma metnindeki iletişim adresi (`PRIVACY_CONTACT`)
- **Google ile giriş:** yayın imzasının SHA-1 ve SHA-256 değerleri Firebase'e eklenir, yoksa yalnız geliştirme sürümünde çalışır
- **GitHub:** README (ne yapar, nasıl çalıştırılır, ekran görüntüleri, kullanılan kaynaklar), SPEC değişiklik günlüğü güncel, son kayıt gönderilmiş
- **Sunum:** Okibi'ye göre yeni slaytlar (önceki "EtiketAI" sunumu yapay zekalı sürümdü, uyarlanacak), canlı demo senaryosu, yedek olarak demo videosu
- **Demo provası:** Hocanın sorabileceği sorular ve cevapları (OCR yapay zeka mı? Şifre nasıl saklanıyor? Barkod bulunmazsa ne oluyor? Sözlüğü nereden aldınız?)
  - Not: Kamera açıkken telefon belleği azalırsa Android uygulamayı kapatabilir; açılınca oturum hatırlanır, fotoğraf yeniden çekilir.

---

## 6. Riskler ve önlemler

| Risk | Olasılık | Önlem |
|---|---|---|
| İnternet/ağ sorunu yüzünden paketler indirilemez | Orta | Adım 0'da test, gerekirse ağ/VPN/güvenlik duvarı kontrolü |
| Java 27 ile Android derlemesi hata verir | Orta | Flutter'ı Android Studio'nun JDK'sına yönlendirmek |
| Emülatör sanallaştırma yüzünden açılmaz/yavaş | Düşük-orta | Asıl test gerçek telefonda zaten |
| OCR bulanık/parlak fotoğrafta kötü okur | Yüksek | Kısa metin → sarı kuralı; demoda iyi ışıkta net etiket kullanmak |
| Türk ürünleri Open Food Facts'te yok | Yüksek | SPEC'teki gibi etiket taramasına yönlendirme; demoda kayıtlı olduğu doğrulanmış ürün |
| Sözlük eksik/yanlış | Orta | Otomatik testler + kaynakla kontrol + gerçek ürün denemesi |
| 3 haftaya sığmama | Orta | Adım 10 tamamen atlanabilir; zorunlu 5 özellik 9. adımda biter |
| Hoca OCR'ı yapay zeka sayar | Düşük | Yedek plan: aynı ekranda metni elle yazma/yapıştırma; kural motoru değişmez |
| iOS'ta hiç denenmemiş olması | Kesin | SPEC'te açıkça yazıyor; izin metinleri ve ayarlar yine de eklenecek |

---

## 7. Sizden istenecekler (sırası gelince)

- Adım 0: Telefonu USB ile bağlamak, telefonda "USB hata ayıklamaya izin ver" onayı, GitHub girişini tarayıcıda kendiniz yapmak
- Adım 1: GitHub deposunun herkese açık mı gizli mi olacağı (hocanın görebilmesi gerekir)
- Adım 5: Sözlüğü kaynaklarla bir kez gözden geçirmek
- Adım 11: Elinizdeki 10–15 gerçek ürünle test etmek
- Hocaya: OCR sorusu (SPEC 8. bölüm). Kısa bir e-posta taslağı isterseniz yazarım.

---

## 8. Bu planda SPEC'e göre değişen bir şey var mı?

Hayır, plan SPEC 1.0'a uyuyor. Uygulama sırasında SPEC'e eklenmesi gereken iki küçük güncelleme olacak (sürüm 1.1, değişiklik günlüğüne yazılır):
1. K4'teki örnek barkodun gerçekten doğrulanmış bir ürünle değiştirilmesi
2. Open Food Facts User-Agent'ında iletişim e-postasının bulunduğu bilgisi

Başlamak için: **"Adım 0'ı yapalım"** yazmanız yeterli.

# Okibi

Okibi, gıda alerjisi, intoleransı ya da diyet tercihi olan kişilerin paketli bir ürünün kendilerine uygun olup olmadığını barkoddan veya etiket fotoğrafından saniyeler içinde, nedeniyle birlikte görmesini sağlar.

BLP211 Mobil Programlama final projesi · Eren Gölbaşı · 25380101030

## 1. Ekran görüntüleri

İlk üç tablo Android emülatöründe, örnek bir hesapla alındı. Barkod sonuçları Open Food Facts'teki gerçek kayıtlardır.

| Tanıtım ve hassasiyet seçimi | Ana sayfa | Uygun görünüyor | Uygun değil |
| --- | --- | --- | --- |
| ![Tanıtımda hassasiyet seçimi](screenshots/tanitim.png) | ![Ana sayfa](screenshots/ana_ekran.png) | ![Yeşil sonuç](screenshots/sonuc_uygun.png) | ![Kırmızı sonuç ve nedenleri](screenshots/sonuc_uygun_degil.png) |

| Etiketi kırpma | Etiket sonucu | Geçmiş | Profil |
| --- | --- | --- | --- |
| ![Etiket fotoğrafını kırpma](screenshots/etiket_kirpma.png) | ![Etiketten çıkan sonuç](screenshots/sonuc_etiket.png) | ![Geçmiş listesi](screenshots/gecmis.png) | ![Profil](screenshots/profil.png) |

| İstatistik | Market | Açık tema | Giriş |
| --- | --- | --- | --- |
| ![İstatistik](screenshots/istatistik.png) | ![Market](screenshots/market.png) | ![Açık temada ana sayfa](screenshots/ana_ekran_acik_tema.png) | ![Giriş ekranı](screenshots/giris.png) |

**iPhone simülatöründe** (iPhone 16e, otomatik cihaz testi sırasında):

| Ana sayfa | Barkod sonucu | Etiket sonucu | Geçmiş |
| --- | --- | --- | --- |
| ![iPhone'da ana sayfa](screenshots/ios_ana_sayfa.png) | ![iPhone'da barkod sonucu](screenshots/ios_barkod_sonucu.png) | ![iPhone'da etiket sonucu](screenshots/ios_etiket_sonucu.png) | ![iPhone'da geçmiş](screenshots/ios_gecmis.png) |

## 2. Özellikler

**Zorunlu özellikler (SPEC 2.1)**

- **Hesap:** Kullanıcı e-posta ve şifreyle ya da Google hesabıyla girer; her hesabın profili ve geçmişi kendine aittir.
- **Profil:** Kullanıcı 28 hassasiyet arasından seçim yapar, listede olmayan maddeleri de kendisi yazar.
- **Etiket tarama:** Kamera ya da galeri fotoğrafındaki içindekiler yazısı telefonda okunur, sonuç yeşil, sarı ya da kırmızı olarak nedeniyle gösterilir.
- **Barkod okutma:** Ürünün içindekileri Open Food Facts'ten alınıp aynı kurallarla değerlendirilir, ürün yoksa kullanıcı etiket taramaya yönlendirilir.
- **Geçmiş:** Her tarama hesaba kaydedilir, uygulama kapanıp açılınca da durur ve yeniden açılabilir.

**Sonradan eklenenler (nedenleri SPEC 9. bölümde)**

- **Güvenli ürünlerim:** Uygun çıkan ürünler yıldızlanır; profil değişince eski yeşil sonuç "Yeniden tarayın" uyarısı verir.
- **Sesli okuma:** Sonuç Türkçe, İngilizce ya da Almanca hazır seslerle okunur.
- **Paylaşma:** Sonuç, kişisel seçimleri yazmayan resimli bir kart olarak gönderilir.
- **İstatistik:** Kaç ürünün uygun, dikkat ya da uygun değil çıktığı ve en çok neyin uyardığı gösterilir.
- **Görünüm ve Market:** Açık ve koyu tema vardır; taradıkça kazanılan coinle tema, yazı tipi ve ses alınır.
- **Tanıtım:** Yeni hesapta dört kısa sayfa hassasiyetleri seçtirir ve uygulamayı anlatır.

**Renkler ne demek?** Kırmızı: seçilen bir madde kesin var. Sarı: "içerebilir" yazıyor, şüpheli bir madde var ya da metinden emin olunamadı. Yeşil: seçilenlerle eşleşme yok. Uygulama bilgilendirir, tıbbi tavsiye vermez; ambalaj ayrıca kontrol edilmelidir.

## 3. Çalıştırma adımları (Windows, macOS, Linux)

**Gerekenler:** Git, Flutter 3.47 ya da daha yenisi (Dart 3.13), Android Studio (Android SDK ve bir emülatör) ve internet. Komutlar üç işletim sisteminde de aynıdır; Windows'ta PowerShell ya da Git Bash, macOS ve Linux'ta Terminal kullanılır.

1. Kurulum denetlenir: `flutter doctor`
   Beklenen sonuç: "Flutter" ve "Android toolchain" satırlarında yeşil işaret görünür. Lisans uyarısı çıkarsa `flutter doctor --android-licenses` çalıştırılır.
2. Repo indirilir: `git clone https://github.com/ErenGolbasi/blp211-final-25380101030.git`
   Beklenen sonuç: `blp211-final-25380101030` klasörü oluşur. Repo gizli olduğu için GitHub girişi istenebilir.
3. Klasöre girilir: `cd blp211-final-25380101030`
   Beklenen sonuç: Hata alınmaz.
4. Paketler yüklenir: `flutter pub get`
   Beklenen sonuç: "Got dependencies!" yazar.
5. Emülatör açılır: Android Studio > Device Manager > oynat düğmesi. Terminalden açmak için `flutter emulators` ile adı bulunur, `flutter emulators --launch <ad>` çalıştırılır.
   Beklenen sonuç: `flutter devices` listesinde bir Android cihaz görünür.
6. Uygulama çalıştırılır: `flutter run`
   Beklenen sonuç: İlk derleme birkaç dakika sürer, ardından Okibi'nin giriş ekranı açılır.
7. Testler çalıştırılır (isteğe bağlı): `flutter test`
   Beklenen sonuç: "All tests passed!" yazar.

**İlk giriş:** "Hesap oluştur"a dokunulur, e-posta ve şifre yazılır, gelen bağlantıya dokunulup "Doğruladım"a basılır. E-posta spam klasörüne düşebilir. Google ile giriş yalnız geliştiricinin imzasıyla derlenen sürümde çalışır (bkz. 8. bölüm), e-posta ile giriş her sürümde çalışır.

**Emülatörde denemek için**

- **Etiket (K3, K13):** `docs/ornekler/ornek_etiket.png` emülatör penceresine sürüklenip bırakılır, uygulamada Etiket tara > Galeri ile seçilir. Gluten seçiliyse "Buğday unu: gluten içerir." sonucu çıkar.
- **Barkod (K4):** Emülatör bilgisayar kamerasıyla açılır (Device Manager > Edit > Camera Back: Webcam0) ve `docs/ornekler/ornek_barkod.png` telefondan ya da çıktıdan kameraya gösterilir. En kolayı gerçek telefon kullanmaktır.
- **Yavaş emülatör:** Ayarlar > Erişilebilirlik altından animasyonlar kapatılırsa hareketli arka plan da durur ve uygulama hızlanır.

**Cihaz testi (isteğe bağlı):** Emülatör açıkken `flutter drive --driver=test_driver/integration_test.dart --target=integration_test/cihaz_test.dart` çalıştırılır. Test hesabı, barkod sorgusunu, yazı okumayı, çeviriyi ve sesi gerçek cihazda dener. Beklenen sonuç: "All tests passed."

**iPhone simülatörü (yalnız macOS):** Xcode kurulu bir Mac'te aynı komutlar geçerlidir. Etiket okuma için gereken ML Kit dosyalarını ilk derlemede `ios/mlkit_modelleri.sh` indirir. Mac yoksa aynı test GitHub'ın Mac bilgisayarında çalıştırılabilir: Actions > "iOS denemesi" > Run workflow.

## 4. Proje yapısı

Ekranlar, veri sınıfları ve iş kuralları ayrı klasörlerdedir. Her dosyanın ilk satırında ne iş yaptığı yazar.

| Dosya | Görevi |
| --- | --- |
| `lib/main.dart` | Firebase'i ve görünüm ayarını hazırlar, uygulamayı başlatır (`MyApp`) |
| `lib/app_strings.dart` | Ekranda görünen bütün Türkçe yazılar ve hassasiyet listesi (`AppStrings`) |
| `lib/app_theme.dart`, `app_looks.dart`, `app_shape.dart`, `app_fonts.dart` | Renkler, temalar, düğme biçimleri ve yazı tipleri |
| **Modeller** | |
| `lib/models/sensitivity.dart` | `Sensitivity`, `SensitivityGroup`: seçilebilen hassasiyetler ve kategorileri |
| `lib/models/dictionary.dart` | `Dictionary`: `assets/dictionary/tr.json` sözlüğü (anahtar kelimeler, E kodları, istisnalar) |
| `lib/models/analysis.dart`, `result_status.dart` | `AnalysisResult`, `Finding`, `ResultStatus`: analiz sonucu ve bulgular |
| `lib/models/off_product.dart` | `OffProduct`: Open Food Facts'ten gelen ürün |
| `lib/models/scan_record.dart` | `ScanRecord`: geçmişteki bir tarama |
| `lib/models/user.dart`, `wallet.dart`, `shop_item.dart` | Kullanıcı, coin cüzdanı ve market ürünleri |
| **Ekranlar** | |
| `lib/screens/login_screen.dart`, `register_screen.dart`, `verify_email_screen.dart`, `account_setup_screen.dart` | Giriş, hesap oluşturma, e-posta doğrulama, kullanıcı adı ve açık rıza |
| `lib/screens/onboarding_screen.dart` | Hassasiyet seçtiren tanıtım |
| `lib/screens/main_shell.dart` | Alt sekme çubuğu; sekmeler: `home_tab`, `history_tab`, `market_tab`, `stats_tab`, `profile_tab` |
| `lib/screens/label_camera_screen.dart`, `label_crop_screen.dart`, `label_scan_screen.dart` | Etiket kamerası, fotoğraf kırpma, etiketi okuma |
| `lib/screens/barcode_screen.dart`, `product_lookup_screen.dart` | Barkod kamerası, ürünü arama |
| `lib/screens/result_screen.dart` | Renkli sonuç ve nedenleri |
| `lib/screens/looks_screen.dart`, `fonts_screen.dart`, `speech_screen.dart`, `privacy_screen.dart` | Temalar, yazı tipleri, sesli okuma, aydınlatma metni |
| **İş kuralları** | |
| `lib/services/analyzer.dart` | `Analyzer`: kural motoru. "İçermez" cümleleri, İngilizce beyanlar ve bozuk okunan kelimeler `analyzer_claims`, `analyzer_english_claims` ve `analyzer_ocr` dosyalarındadır |
| `lib/services/label_reader.dart`, `reading_merger.dart`, `cylinder_unwrap.dart` | Fotoğraftaki yazıyı okuma, okumaları birleştirme, yuvarlak paketi düzleştirme |
| `lib/services/off_client.dart`, `product_evaluator.dart`, `ingredient_check.dart` | Open Food Facts sorgusu, ürünü değerlendirme, metnin gerçekten içindekiler listesi olup olmadığı |
| `lib/services/auth_service.dart`, `firebase_auth_backend.dart` | Hesap işlemleri ve Firebase bağlantısı |
| `lib/services/profile_store.dart`, `history_store.dart`, `wallet_store.dart` | Profil, geçmiş ve cüzdan depolarının arayüzleri; gerçekleri `firestore_*.dart` dosyalarında |
| `lib/widgets/` | Birden çok ekranda kullanılan parçalar (sonuç kartı, tarama düğmesi, pencereler) |
| **Öteki klasörler** | |
| `assets/` | Sözlük, yazı tipleri ve ses kayıtları |
| `test/` | Otomatik testler |
| `integration_test/`, `test_driver/` | Emülatörde ya da telefonda çalışan cihaz testi |
| `firestore.rules` | Her kullanıcının yalnız kendi verisine erişmesini sağlayan güvenlik kuralları |
| `tool/` | Bilgisayarda çalışan yardımcılar: ikon çizimi, ses üretimi, güvenlik kuralı denemesi |
| `docs/` | Plan, tasarım belgeleri, kabul testleri ve örnek görseller |

**Tarama nasıl işler?**

```
Etiket fotoğrafı → yazıyı okuma (telefonda) ─┐
                                              ├→ kural motoru + sözlük → sonuç → geçmiş
Barkod → Open Food Facts → ürün metni ───────┘          ↑ seçili hassasiyetler
```

## 5. Veri saklama

| Veri | Nerede? | Neden? |
| --- | --- | --- |
| E-posta ve şifre | Firebase Authentication | Şifre uygulamada tutulmaz; e-posta doğrulama ve şifre sıfırlama hazır gelir |
| Kullanıcı adı, hassasiyetler, geçmiş, coin | Cloud Firestore, `users/{uid}` bölümü | Kullanıcı başka telefondan girince verileri gelir; telefonda bir kopya durduğu için internetsiz de çalışır |
| Tema, yazı tipi ve ses ayarı | `shared_preferences` (telefonda) | Telefona özel küçük tercihlerdir, hesaba yazılması gerekmez |
| Alerjen sözlüğü | `assets/dictionary/tr.json` | Uygulamayla gelir, internetsiz çalışır |
| Ürün bilgisi | Open Food Facts API'sinden anlık alınır | Güncel kalır; yalnız tarama sonucu saklanır |

İlk sürümde veriler telefondaki sqflite veritabanındaydı. Veriler yalnız o telefonda kaldığı için hesaba bağlı Firebase'e geçildi (SPEC 1.12). Etiket fotoğrafı ve okunan metin saklanmaz, telefondan dışarı gönderilmez. Hassasiyetler sağlık bilgisi sayılabildiği için hesap verisi açık rızadan önce yazılmaz.

`google-services.json` ve `firebase_options.dart` içindeki anahtarlar gizli değildir: her Firebase uygulamasının içinde bulunur ve yalnız projeyi tanıtır. Verileri giriş zorunluluğu ve `firestore.rules` korur.

## 6. Paketler

| Paket | Kullanım nedeni |
| --- | --- |
| `firebase_core` | Uygulamayı Firebase projesine bağlar |
| `firebase_auth` | E-posta ve şifreyle güvenli giriş, e-posta doğrulama, şifre sıfırlama |
| `cloud_firestore` | Profil ve geçmişi hesapta saklar, internetsizken telefondaki kopyayla çalışır |
| `google_sign_in` | Google hesabıyla giriş |
| `camera` | "İçindekiler" bölümünü çerçeveleyen, uygulamaya ait etiket kamerası |
| `image_picker` | Etiket fotoğrafını galeriden seçtirir |
| `google_mlkit_text_recognition` | Fotoğraftaki yazıyı telefonun içinde okur |
| `google_mlkit_translation` | Barkodla gelen İngilizce içindekileri telefonun içinde Türkçeye çevirir |
| `mobile_scanner` | Barkodu kameradan okur |
| `http` | Open Food Facts'ten ürün bilgisini ister |
| `audioplayers` | Hazır ses kayıtlarını çalar |
| `shared_preferences` | Tema, yazı tipi ve ses ayarını telefonda tutar |
| `share_plus` | Sonuç kartını telefonun paylaşma penceresine verir |

Geliştirme için ayrıca `flutter_test` (testler), `integration_test` (cihaz testi) ve `flutter_lints` (kod düzeni denetimi) kullanılır.

## 7. Yapay zeka kullanımı

- **Araç:** Claude Code (Anthropic). Uygulamadaki sesler ayrıca VoxCPM2 modeliyle üretildi.
- **AI'a yazdırılanlar:** Dart kodunun, testlerin ve belgelerin büyük bölümü. İş tek istemle değil, `docs/PLAN.md`'deki adımlara bölünerek verildi; kurallar `AGENTS.md`'dedir.
- **Öğrenci tarafından yapılan ve düzeltilenler:** Uygulamanın fikri ve kapsamı, seçenekler arasındaki kararlar (alt sekmeler, uygulama içi kamera, Firebase, coin ve Market, ikon), her özelliğin telefonda gerçek ürünlerle denenmesi, bulunan hataların bildirilmesi, beğenilmeyen sonuçların geri çevrilmesi. Firebase ve e-posta ayarları da öğrencinin hesabından yapıldı.
- **AI'ın hatası ve fark edilişi:** "Domuz kaynaklı hiçbir bileşen içermez" yazan bir paket, helal seçiliyken kırmızı çıktı. Hata, telefonda gerçek bir paket taranınca fark edildi: kod "domuz" kelimesini görüyor, cümlenin olumsuz olduğunu anlamıyordu. "İçermez" cümleleri için ayrı bir analiz yazıldı (SPEC 1.3). Benzer biçimde bir barkod geçmişe Bulgarca adıyla ("Ети Карам") kaydedilince ürün kayıtlarının gönüllülerce, farklı dillerde girildiği görüldü (SPEC 1.27 ve 1.28).
- **En zor an:** Şişe gibi yuvarlak paketlerin okunması. Kavis yüzünden harfler birbirine giriyor, "İçindekiler" başlığı bile bulunamıyordu. Tek dokunuşta üç kare çekme, görüntüyü düzleştirme ve bir harfi yanlış okunan kelimeleri tanıma birlikte çözdü (SPEC 1.7).

Hafta hafta kullanılan istemler `AI_GUNLUGU.md` dosyasındadır. Ürünün uygun olup olmadığına yapay zeka karar vermez; kararı sözlük ve kurallar verir. Yazıyı okuyan ve çeviren hazır ML Kit modelleri yalnız metin üretir.

## 8. Bilinen eksikler

- **iOS yalnız simülatörde denendi:** Cihaz testi iPhone 16e simülatöründe geçti (26.12.2026). Simülatörde kamera olmadığı için kamerayla barkod okuma ve etiket çekme, ayrıca Google ile giriş gerçek bir iPhone'da denenmedi.
- **Google ile giriş imzaya bağlıdır:** Google, yalnız geliştiricinin kayıtlı imzasını tanır. Başka bilgisayarda derlenen sürümde e-posta ile girilmelidir.
- **Doğrulama e-postası spam'e düşebilir:** Uygulamanın kendi alan adı yoktur; ekranda bu konuda uyarı vardır.
- **Her ürün bulunmaz:** Open Food Facts'te Türkiye ürünlerinin bir kısmı yoktur ya da eksiktir; etiket taraması bu yüzden vardır.
- **Kötü fotoğraf okunmaz:** Parlak, buruşuk ya da çok küçük yazılı etikette sonuç sarı çıkabilir. Bir iki maddelik kısa listeler de doğrulanamayıp sarı olabilir.
- **Kendi yazılan maddelerde eş anlamlı bilinmez:** "Tarçın" yazılırsa yalnız "tarçın" aranır.
- **Coin sunucuda denetlenmez:** Ücretsiz planda sunucu kodu yoktur; teknik bilgisi olan biri kendine coin yazabilir. Coin gerçek para değildir ve hiçbir güvenlik özelliğini açmaz.
- **Mağazada yayımlanmadı:** Yayından önce alan adı ve KVKK'nın uygulama dışındaki işlemleri (yurt dışı aktarım sözleşmesi ve bildirimi) tamamlanmalıdır.

## 9. Kabul ölçütleri

Adımlar ve beklenen sonuçlar [SPEC.md](SPEC.md) 7. bölümde, denemelerin yeri ve günü [docs/KABUL_TESTLERI.md](docs/KABUL_TESTLERI.md) dosyasındadır.

| No | Özellik | Sonuç |
| --- | --- | --- |
| K1 | Hesap | Geçti |
| K2 | Profil | Geçti |
| K3 | Etiket tarama | Geçti |
| K4 | Barkod | Geçti |
| K5 | Barkod bulunamadı | Geçti |
| K6 | Geçmiş | Geçti |
| K7 | Hesaba eşitleme | Geçti |
| K8 | Hesap silme | Geçti |
| K9 | Güvenli ürünlerim | Geçti |
| K10 | Kendi yasaklı maddelerim | Geçti |
| K11 | Süt ve laktoz | Geçti |
| K12 | İstatistik | Geçti |
| K13 | Galeriden seçme | Geçti |
| K14 | Sesli okuma | Geçti |
| K15 | Paylaşma | Geçti |
| K16 | Tema | Geçti |
| K17 | Coin | Geçti |
| K18 | Market | Geçti |
| K19 | Yazı tipleri | Geçti |
| K20 | Market sesleri | Geçti |
| K21 | Tanıtım | Geçti |
| K22 | Google ile giriş | Geçti (geliştiricinin imzasıyla) |

SPEC: [SPEC.md](SPEC.md) (sürüm v1.32)

Ürün verileri [Open Food Facts](https://world.openfoodfacts.org) gönüllülerinindir (ODbL). Yazı tipleri SIL Open Font License ile dağıtılır.

# AGENTS.md – Yapay zeka aracına verilen kurallar

**Proje:** Okibi, paketli gıdaların içindekiler listesini kullanıcının alerji ve diyet hassasiyetlerine
göre kontrol edip sonucu yeşil, sarı ya da kırmızı olarak nedeniyle gösteren bir Flutter uygulamasıdır.

Bu dosya, projede kod yazan her yapay zeka aracının uyması gereken kalıcı kurallardır. Claude Code'a özel
teknik notlar `CLAUDE.md` dosyasındadır.

## 1. Önce okunacaklar

1. `SPEC.md`: sözleşmedir. Uygulamanın ne yapacağını yalnız o belirler.
2. `docs/PLAN.md`: işin adımları ve sırası.
3. `docs/KABUL_TESTLERI.md`: K1–K22 ölçütlerinin sonuçları.

## 2. Çalışma biçimi

İş tek seferde değil, küçük parçalar hâlinde verilir:

1. **Konuş:** Yeni bir iş önce yollarıyla birlikte anlatılır, öğrenci birini seçer.
2. **Yaz:** Karar `SPEC.md`'ye ve değişiklik günlüğüne eklenir; büyük işlerde `docs/superpowers/specs` içine
   kısa bir tasarım, `docs/superpowers/plans` içine görev listesi yazılır.
3. **Test et:** Önce hatayı ya da yeni davranışı gösteren test yazılır, kaldığı görülür.
4. **Kodla:** Testi geçiren en sade kod yazılır.
5. **Denetle:** `flutter analyze` temiz, `flutter test` eksiksiz geçer.
6. **Kaydet:** Her iş kendi dalında, Türkçe ve ne yaptığını anlatan bir commit mesajıyla kaydedilir.
7. **Dene:** Öğrenci uygulamayı telefonda ya da emülatörde dener. Onay vermeden ana dala birleştirilmez.

## 3. Kod yazım kuralları

- **Klasörler:** `lib/models` veri sınıfları, `lib/services` iş kuralları ve dış dünya, `lib/screens` her
  ekran ayrı dosyada, `lib/widgets` ortak parçalar, `test` testler.
- **Adlandırma:** değişken, sınıf ve dosya adları İngilizce; dosyalar `kucuk_harf_alt_cizgi.dart`, sınıflar
  `BuyukHarf`. Ekranda görünen bütün yazılar Türkçedir ve yalnız `lib/app_strings.dart` içinde durur.
- **Açıklamalar** Türkçe ve kısadır; "ne" değil "neden" anlatılır. Her dosyanın başında ne iş yaptığı yazar.
- **Durum yönetimi:** `StatefulWidget` ve `setState`. Provider, Riverpod gibi paket eklenmez.
- **Kural motoru** (`lib/services/analyzer.dart`) saf Dart'tır ve aynı metne her zaman aynı sonucu verir.
- **Dış dünya** (kamera, internet, Firebase, ses) bir arayüzün arkasındadır; testlerde sahtesi kullanılır,
  testler gerçek hesaba ve internete dokunmaz.
- **Renkler** `context.colors`, biçimler `context.shape` üzerinden alınır; koda sabit renk yazılmaz.

## 4. Kullanılan paketler

`firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `camera`, `image_picker`,
`google_mlkit_text_recognition`, `google_mlkit_translation`, `mobile_scanner`, `http`, `audioplayers`,
`shared_preferences`, `share_plus`. Nedenleri `README.md` 6. bölümdedir. Bu listede olmayan paket,
`SPEC.md` güncellenmeden eklenmez.

## 5. Yapay zekanın yapmaması gerekenler

- `SPEC.md`'de yazmayan özellik eklemek ya da bir özelliği sessizce çıkarmak.
- Şifre, token, gizli anahtar, imza dosyası ya da e-posta adresini koda, teste veya repoya yazmak. Gizli
  bilgiler `.env` ve `.gitignore`'daki dosyalarda kalır.
- Emin olunamayan bir sonucu yeşil göstermek. Metin okunamadıysa, doğrulanamadıysa ya da seçimler
  yüklenemediyse sonuç yeşil olmaz.
- Uygunluk kararını yapay zekaya verdirmek; karar yalnız sözlük ve kurallarla verilir.
- Kullanıcının verisini açık rızadan önce kaydetmek, fotoğrafı ya da okunan metni telefondan dışarı göndermek.
- Kalan bir testi silmek ya da geçsin diye gevşetmek.
- Denenmemiş bir şeye "çalışıyor" demek.
- Öğrencinin onayı olmadan ana dala birleştirmek, GitHub'a göndermek ya da canlı Firebase kurallarını
  değiştirmek.
- Gerçek bir kişinin sesini yazılı izni olmadan taklit etmek.

## 6. Komutlar

```
flutter pub get
flutter analyze
flutter test
flutter run
```

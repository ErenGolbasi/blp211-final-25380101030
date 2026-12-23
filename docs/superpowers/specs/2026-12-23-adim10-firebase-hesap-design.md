# Firebase hesapları ve hesaba eşitleme – tasarım (SPEC 1.12)

Durum: kullanıcı 23.12.2026'da onayladı ("başla"). SMS yok, KVKK'nın uygulama dışı kısmı sonra,
uygulama içi kısmı şimdiden hazır olacak.

## Amaç

- E-posta + şifre ya da Google ile giriş; kullanıcı adı ayrı.
- Hassasiyetler, geçmiş ve silinenler telefonda değil hesapta durur; başka telefonda da görünür.
- Yayımlamaya hazırlık: aydınlatma metni, açık rıza, uygulama içinden hesap silme.

Kapsam dışı: telefon numarası, SMS, Apple ile giriş, eski deneme hesaplarını taşıma.

## Yaklaşımlar

1. **Veriler yalnız Firestore'da (seçilen).** Firestore telefonda kendi kopyasını tutar ve eşitler.
   En az kod, eşitleme hatası riski düşük.
2. sqflite + Firestore arasında kendi eşitlememiz. Çakışma çözmek gerekir; süre ve hata riski yüksek.
3. sqflite kalır, Firestore yalnız yedek olur. Başka telefonda canlı görünmez.

## Parçalar

| Parça | Görev |
|---|---|
| `AuthBackend` / `FirebaseAuthBackend` | Kayıt, giriş, Google, doğrulama, şifre sıfırlama, yeniden doğrulama, hesap silme |
| `AccountStore`, `ProfileStore` / `FirestoreAccountStore` | `users/{uid}` belgesi: kullanıcı adı, onay, hassasiyetler |
| `HistoryStore` / `FirestoreHistoryStore` | `users/{uid}/scans` ve `users/{uid}/deleted_scans` |
| `AuthService` | Hangi ekranın açılacağına karar verir: `AuthStep` = giriş, doğrulama, hesabı tamamlama, hazır |
| `firestore.rules` | Herkes yalnız kendi bölümüne erişir; e-postası doğrulanmamış hesap erişemez |

Testlerde Firebase kullanılmaz; her parçanın bellekte çalışan sürümü vardır.

## Önemli kararlar

- **Yanlış yeşil verilmez:** hassasiyet belgesi telefonda yoksa ve internet de yoksa `load` hata verir,
  boş küme dönmez.
- **Çevrimdışı yazma beklenmez:** Firestore'da `set()` sunucu cevap verene kadar bitmez. Geçmiş yazımı
  beklenmeden devam eder; kayıt telefondaki kopyada hemen görünür.
- **Onay önce, veri sonra:** kullanıcı adı ve onay kaydedilmeden `users/{uid}` belgesi oluşmaz.
- **Hesap silme sırası:** yeniden doğrula → taramalar → silinenler → kullanıcı belgesi → giriş hesabı.
- **Kullanıcı adı benzersiz değil:** girişte kullanılmaz.
- Google girişinde görünen destek e-postası depoya yazılmaz.
- Metindeki iletişim adresi derlerken `--dart-define=PRIVACY_CONTACT=…` ile verilir.

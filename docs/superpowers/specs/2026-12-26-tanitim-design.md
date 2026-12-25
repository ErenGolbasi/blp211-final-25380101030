# Kurulumlu tanıtım (SPEC 1.29)

**Neden:** Yeni hesap açan kişi hassasiyet seçmeden Ana sayfaya düşüyordu; ilk taraması
"Profilde hassasiyet seçilmedi" diyordu.

## Yollar
- A. Girişten önce slaytlar: en kısa iş, ama yalnız anlatır. Hassasiyet burada seçtirilemez,
  çünkü açık rıza daha alınmamıştır (KVKK).
- **B. Hesap tamamlanınca kurulum (kullanıcı bunu seçti, 26.12.2026):** anlatırken seçimi de yaptırır.
- C. Ana sayfada ipucu balonları: yapması en uzun, ekran düzeni değişince bozulur.

## Tasarım
- `OnboardingScreen`: dört sayfalı `PageView`, altta noktalar ve düğme, üstte "Geç".
- Yalnız "Hesabı tamamla"dan sonra açılır. "Görüldü" bilgisi saklanmaz, yeni alan gerekmez;
  var olan hesaplar bu adımdan geçmediği için tanıtımı görmez.
- Hassasiyetler önce depodan okunur, üzerine eklenir. Okunamazsa seçim sayfası kapalı kalır ve
  hiçbir şey yazılmaz: boş kümenin üstüne yazmak yanlış yeşile yol açardı.
- Seçim değiştiyse sayfadan çıkarken (Devam, kaydırma ya da "Geç") kaydedilir.
- Profil'den açılınca Profil'deki işaretlerle başlar, kaydedilen seçim Profil'e geri verilir;
  yoksa Profil'deki "Kaydet" eski işaretleri geri yazardı.
- Tam liste, Profil'deki kategorilerle aynı parçadır (`SensitivityGroupTile`).
- Yeni paket yok; renk, biçim ve yazı tipi temadan gelir. Döngülü hareket `canLoop`'a bakar.

## Kapsam dışı
Girişten önceki tanıtım, video, kamera izni isteme.

# Adım 6b — "İçindekiler" kuralı ve uygulama içi etiket kamerası (kısa tasarım)

Durum: onaylandı (21.12.2026). SPEC 1.2'ye dayanır.

## Neden
Telefonda denendi: alakasız yazılar (marka, barkod çevresi) okununca seçili kelimeler bulunmadığı
için sonuç yanlışlıkla **yeşil** çıkıyordu. Kullanıcı ayrıca telefonun kendi kamerası yerine
Okibi arayüzüne uygun, içinde uyarı olan bir kamera istedi.

## Kararlar (kullanıcı onayladı)
1. OCR metninde "İçindekiler" başlığı yoksa analiz yapılmaz, Sonuç açılmaz, renk gösterilmez.
   Uyarı penceresi: "İçindekiler bölümü bulunamadı. Lütfen yalnızca 'İçindekiler' yazan bölümü
   çekin." — "Tekrar çek" (kamerayı yeniden açar) / "Kapat" (Ana sayfa).
2. Başlık bulunursa yalnızca başlıktan metnin sonuna kadarki kısım analiz edilir.
3. Başlık OCR hatalarına toleranslı aranır (büyük/küçük, Türkçe harfsiz, baştaki İ'nin l/1/|
   okunması: "ICINDEKILER", "lçindekiler", "İçindekiler:").
4. Uygulama içi kamera (`camera` paketi): tam ekran canlı görüntü, mor köşeli yol gösterici
   çerçeve, "Yalnızca "İçindekiler" yazan bölümü çerçeveye alın" uyarısı, deklanşör, geri.
   Fotoğraf kırpılmaz. Ses kapalı (`enableAudio: false`).
5. Kamera izni Okibi içinde istenir; reddedilirse "Kamera izni gerekli" yazar, geri dönülür.
   Kamera yoksa/başlatılamazsa aynı ekran yerine `unexpectedError`.
6. Uygulama arka plana gidince kamera kapatılır, dönünce yeniden açılır (paket gereği).
7. Barkod (Adım 8) metni bu kurala tabi değil.
8. `image_picker` kodu kaldırılır (galeri, Adım 10'da istenirse geri eklenir); KVKK için
   kullanılmayan izin/paket tutulmaz. Fotoğraf okunduktan sonra silinir (değişmedi).

## Yaklaşımlar
- **Seçilen: `camera` paketi** (SPEC 1.2'ye eklendi).
- `image_picker`: telefonun kamerası; içine uyarı konamaz → elendi.
- `mobile_scanner`: canlı görüntü var ama OCR için net fotoğraf çekme yok → elendi.

## Yapı
- Saf fonksiyon `String? ingredientsSection(String text)` (analyzer tarafı): başlığı bulur,
  başlıktan sonuna kadar orijinal metni döndürür; yoksa null.
- `LabelReader.takePhoto(BuildContext)` kamera ekranını açar, yol ya da null döndürür (testte sahte).
- `LabelScanScreen` OCR sonrası `ingredientsSection` null ise "bulunamadı" sonucuyla kapanır;
  Ana sayfa uyarı penceresini gösterir.
- Ana sayfa notu (eski 4. madde) yerine uyarı kamera ekranının içinde.

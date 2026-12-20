# Adım 6 (+7) — Etiket tarama ve gerçek Sonuç ekranı (kısa tasarım)

Durum: onaylandı (21.12.2026).

## Amaç
"Etiket tara" → telefon kamerası → ML Kit ile cihaz içinde yazı okuma → Adım 5'in kural motoru →
gerçek Sonuç ekranı. Tanım: **K3** geçer (buğday unu yazan etiket → kırmızı, "Buğday unu: gluten
içerir." görünür).

## Hedefler / hedef olmayanlar
- Hedef: kamera akışı, OCR, analiz, gerçek Sonuç ekranı (PLAN Adım 7 bu adıma katıldı).
- Hedef değil: geçmişe kayıt (Adım 9), barkod (Adım 8), galeriden seçme ve sesli okuma (Adım 10),
  okunan metni gösterme/düzeltme (SPEC §2.3: elle düzeltilmez; Sonuç içeriğinde metin yok).
- Anti-hedef: hata, iptal ya da boş metinde uygulamanın kapanması.

## Yaklaşımlar
- **Seçilen: `image_picker` (telefonun kamera uygulaması) + `google_mlkit_text_recognition`
  (Latin, cihaz içi).** İkisi de SPEC §6 listesinde.
- Uygulama içi kamera (`camera` paketi): SPEC'te yok, eklemek SPEC değişikliği ister; elendi.
- Bulut OCR: internet yalnızca barkod için (SPEC §6); elendi.

## Tasarım
1. Ana sayfa "Etiket tara" → `ImagePicker().pickImage(source: camera)`. Kullanıcı vazgeçerse
   (null) Ana sayfada kalınır, hiçbir şey olmaz.
2. Fotoğraf gelince tam ekran "Etiket okunuyor…" yükleniyor göstergesi.
3. ML Kit Latin tanıyıcı metni okur → kayıtlı profil seçimleri (`ProfileStore`) →
   `Analyzer.analyze` → Sonuç ekranı (`pushReplacement` ile; geri → Ana sayfa).
4. Sonuç ekranı gerçek `AnalysisResult` alır: renkli `ResultCard` (başlık
   Uygun görünüyor / Dikkat / Uygun değil), her bulgu için `describeFinding` cümlesi,
   okunamazsa `unreadableText`, hassasiyet seçilmemişse `noSensitivitiesSelected`,
   altta "Ambalajı kendiniz de kontrol edin".
5. Hata (kamera açılamadı, OCR hatası) → `unexpectedError` bildirimi, Ana sayfada kalınır.
6. Fotoğraf dosyası OCR'dan sonra silinir; tanıyıcı kapatılır (`close()`).
7. iOS `Info.plist`'e `NSCameraUsageDescription` (Türkçe) yazılır; denenemez (Mac yok).
8. Paketler kullanıcının terminalinde `flutter pub add` ile eklenir.
9. Geçmiş sekmesindeki örnek satırlar ve Barkod'un örnek sonucu Adım 8–9'a kadar örnek kalır;
   Sonuç ekranı örnek veriyle de açılabilmeli (ör. örnek `AnalysisResult`).

## Test
- OCR ve kamera bir arayüzün arkasında (`LabelReader`), testte sahtesi kullanılır; gerçek akış
  telefonda K3 ile denenir.
- Widget testleri: sahte okuyucu "İçindekiler: buğday unu, şeker" → Sonuç kırmızı + neden cümlesi;
  vazgeçme → Ana sayfada kalır; hata → hata mesajı; boş metin → sarı + okunamadı.

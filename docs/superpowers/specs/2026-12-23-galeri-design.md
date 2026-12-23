# Galeriden etiket seçme ve kırpma (SPEC 1.17)

Durum: kullanıcı onayladı (23.12.2026).

## Neden
Kullanıcı elindeki fotoğrafı da taramak istiyor. Fotoğraf net ama büyük çekilmiş olabilir; yalnız etiketin
kalması için kırpabilmek istedi.

## Yollar
- **Düğme kamera ekranında (kullanıcı seçti):** tanıdık yer, ana sayfa kalabalıklaşmaz; kamera izni yokken de görünür.
- Düğme ana sayfada: bir dokunuş az, ama sayfa uzar.
- **Kırpma kendi kodumuzla (seçildi):** `dart:ui` yeter, yeni paket ve yeni Android ekranı gerekmez, görünüm uygulamayla aynı kalır.
- `image_cropper` paketi: ek paket ve ayrı tasarım. Seçilmedi.

## Kurallar
- `PhotoPicker` (sahtesi testte) tek fotoğrafın geçici kopyasını verir; asıl dosyaya dokunulmaz.
- Çerçeve fotoğrafın tamamıyla başlar; köşe ve kenarlar küçültür, içi taşır. Değişmezse fotoğraf yeniden kaydedilmez.
- Kırpılmış ya da vazgeçilmiş fotoğrafın geçici kopyaları silinir.
- Sonrası kamerayla aynı yol: `LabelPhoto` → `LabelScanScreen`. Yuvarlak paket düzleştirmesi yok.
- Çok büyük fotoğraf, uzun kenarı yaklaşık 4096 piksele küçültülerek açılır (bellek).

## Kapsam dışı
Çoklu seçim, döndürme, parlaklık ayarı, fotoğrafı saklama.

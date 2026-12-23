# Kategorili geniş liste ve kendi yasaklı maddelerim (SPEC 1.15)

Durum: kullanıcı onayladı (23.12.2026).

## Neden
Kullanıcı daha geniş bir liste ve listede olmayan maddeleri ekleyebilmek istiyor. İncelemede
"Laktoz"un hem süt alerjisini hem laktoz hassasiyetini kapsadığı görüldü: laktozsuz süt de kırmızıydı.

## Yollar
- **Ayrılan seçeneklere yeni kimlik + eski kimliği çevirme (seçildi):** `lactose` → `milk` + `lactose_intolerance`;
  `fish_shellfish` → `fish` + `crustaceans` + `molluscs`; `mustard_celery` → `mustard` + `celery`.
  Çeviri okurken yapılır, koruma azalmaz.
- Eski kimliği koruyup sürüm numarası tutmak: her okumada sürüme bakmak gerekir. Seçilmedi.
- Kendi maddeleri için ayrı veritabanı alanı: kural değişikliği ve canlıya yükleme ister. Seçilmedi;
  `own:tarçın` biçiminde hassasiyet listesinin içinde durur, tarama kaydındaki `checkedFor` ile de çalışır.

## Kurallar
- 28 hassasiyet, dört kategori: Alerjiler (14 yasal alerjen), Beslenme, Katkılar, Diğer. Koşer yok (etiketten anlaşılamaz).
- Laktoz: "laktozsuz süt" bulgu sayılmaz; yalnız o maddeyi kapsar ("laktozsuz süt, krema" kırmızı kalır).
  Ürünün bütünü için laktozsuz deniyorsa ("Laktoz içermez", laktaz enzimi) süt ürünü sarıdır.
  Süt alerjisinde bunların hiçbiri kırmızıyı kaldırmaz.
- Kendi maddesi: en az 3, en çok 40 karakter, en çok 30 madde; virgülle birden çok yazılabilir; "E330" gibi kod olur.
  Kesin geçerse kırmızı, "içerebilir" ise sarı; "tarçın içermez" ve "tarçınsız" bulgu değildir.
  4 harfe kadar olan kelimelerde yalnız bilinen ekler kabul edilir ("bal", "balık"ı yakalamaz).
- Palm yağı: türü yazmayan "bitkisel yağ" sarı. Kafein: kakao ve türü yazmayan çay sarı.

## Kapsam dışı
Kendi maddesi için eş anlamlı önerme, renk seçme, koşer, hazır listelerle başlama.

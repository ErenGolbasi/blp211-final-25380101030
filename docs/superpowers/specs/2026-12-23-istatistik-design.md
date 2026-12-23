# İstatistik sekmesi ve ana sayfa kutusu (SPEC 1.16)

Durum: kullanıcı onayladı (23.12.2026).

## Neden
Kullanıcı kaç ürünün yeşil, sarı ve kırmızı çıktığını ve kendisini en çok neyin uyardığını görmek istiyor.

## Yollar
- **Alt çubukta 4. sekme (kullanıcı seçti):** tek dokunuşla açılır. Çubuk biraz kalabalıklaşır.
- Geçmiş'in içinde simge: zor fark edilir, orada zaten arama ve filtre var.
- Kullanıcının eki: Ana sayfada üç sütunlu küçük kutu; dokununca İstatistik açılır.

## Kurallar
- `computeStats` (saf Dart) kayıt listesinden hesaplar; sonuç hiçbir yere yazılmaz.
- Kayda yeni alan: `foundFor` (uyarı veren hassasiyetlerin kimlikleri; 1.16 öncesinde null).
  Neden cümlelerinden geri çıkarmak kırılgan olurdu. Firestore kuralı değişmez.
- Eski sarı/kırmızı kayıtlar toplamlara girer; listenin altında kaç kayıtta bilgi olmadığı yazar.
- Süre: Tümü (varsayılan; Ana sayfadaki kutuyla aynı sayılar) ve Son 30 gün.
- Renk tek başına anlam taşımaz: her sayının yanında simge ve yazı var.

## Kapsam dışı
Zaman çizgisi grafiği, dışa aktarma, silinen kayıtları sayma, yeni paket.

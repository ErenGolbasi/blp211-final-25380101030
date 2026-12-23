# Geçmiş: arama, filtre, ad düzenleme, Güvenli ürünlerim (SPEC 1.14)

Durum: kullanıcı onayladı (23.12.2026).

## Neden
Geçmiş büyüdükçe ürün bulmak zorlaşıyor; kullanıcı alabildiği ürünleri bir arada görmek istiyor.
İncelemede bir güvenlik sorunu da çıktı: tarama hangi hassasiyetlere göre yapıldığını saklamıyor,
profile yeni alerji eklenince eski yeşil sonuç yeşil görünmeye devam ediyordu.

## Yollar
- **Geçmiş içinde filtre (seçildi):** tek liste, basit.
- Dördüncü sekme: göz önünde, ama alt çubuk kalabalık ve ikinci benzer liste olur.
- Favorileri ayrı bölüme kopyalamak: aynı kaydın iki kopyası olur, eşitlenmesi gerekir. Seçilmedi; kayda `favorite` alanı eklendi.

## Kurallar
- Kayda üç alan eklenir: `checkedFor` (o anki hassasiyetler; eski kayıtta yok), `barcode`, `favorite`.
- Yeşil kayıt şu durumlarda uyarılıdır (`staleReason`):
  1. Aynı barkodun kayıttan sonraki en yeni taraması sarı ya da kırmızı.
  2. Profilde, kaydın bakmadığı bir hassasiyet var (eski kayıtta: herhangi bir hassasiyet seçili) ya da profil okunamadı.
- Uyarılı kayıt listede yeşil değil sarı noktalıdır, "Yeniden tarayın" yazar; açılınca kartın üstünde nedeni yazar. Kayıtlı sonuç değiştirilmez.
- Yıldız yalnız yeşil, uyarısız ve en az bir hassasiyetle yapılmış kayıtta eklenebilir; favoriden çıkarmak her zaman olur.
- "Tümünü sil" favorilere dokunmaz. Favori kaydırılırsa önce onay sorulur.
- Arama ürün adında, Türkçe harfe ve büyük-küçük harfe bakmadan; yazılan her kelime geçmeli. Filtreyle birlikte çalışır.
- Titreşim: yeni sonuçta (kırmızıda en güçlü), yıldızda ve silmede. Eski kayıt açılınca titremez.

## Kapsam dışı
Etiketten taranan aynı ürünü tanımak (numarası yok), sıralama seçenekleri, toplu düzenleme.

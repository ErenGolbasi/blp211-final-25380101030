# AI günlüğü

BLP211 final projesi (Okibi) · Eren Gölbaşı · 25380101030

**Nasıl hazırlandı?** Proje Claude Code ile geliştirildi. Bu tablo, araçtaki oturum kayıtlarından 26.12.2026'da derlendi. İstemler o gün yazıldığı gibidir; uzun olanlar "…" ile kısaltıldı. Yapılan işler git geçmişindeki kayıtlarla karşılaştırılabilir.

## Proje 1. hafta (10–13 Aralık 2026)

| Hafta | Araç | Verilen istem (prompt) | AI'ın ürettiği | Düzeltilmesi gereken | Öğrenilen |
| --- | --- | --- | --- | --- | --- |
| 1 · 10 Ara | Claude Code | "projeyi böyle değil vs code da hot reload hot restart yapabileceğim şekilde yapalım …" | Flutter projesi, adım adım plan ve VS Code çalıştırma ayarı | Telefonda yalnız siyah ekran çıktı | Kablosuz hata ayıklamada uygulama bağlantıyı bekler; siyah ekran her zaman kod hatası değildir |

## Proje 2. hafta (14–20 Aralık 2026)

| Hafta | Araç | Verilen istem (prompt) | AI'ın ürettiği | Düzeltilmesi gereken | Öğrenilen |
| --- | --- | --- | --- | --- | --- |
| 2 · 16 Ara | Claude Code | "çıkış solda olsun, diğerleri okey, giriş şifre kontrolü de yapsın veritabanı da hazır olsun …" | Alt sekmeli ekranlar, giriş ve hesap oluşturma, yerel veritabanı, şifre özeti | Son incelemede hata olunca kilitli kalan düğme bulundu | Ekranı kodlamadan önce küçük bir deneme görmek karar vermeyi kolaylaştırır |
| 2 · 20 Ara | Claude Code | "onaylıyorum devam et" (profil kaydı tasarımı) | Seçimlerin hesaba bağlı kaydı ve testleri | Yok; K2 telefonda geçti | Veritabanına ekrandaki ad değil, değişmeyen bir kimlik (`gluten`) yazılır |

## Proje 3. hafta (21–27 Aralık 2026)

| Hafta | Araç | Verilen istem (prompt) | AI'ın ürettiği | Düzeltilmesi gereken | Öğrenilen |
| --- | --- | --- | --- | --- | --- |
| 3 · 21 Ara | Claude Code | "göndermeden önce [Tarım Bakanlığı alerjen sayfası] bu link ile tr.json dosyasını karşılaştır … eklemen gereken varsa ekle" | Kural motoru, alerjen sözlüğü ve kaynak karşılaştırması | Acı bakla listede yoktu; sonraki sürüme bırakıldı, 1.15'te eklendi | AI'ın hazırladığı liste resmî kaynakla karşılaştırılmadan kullanılmaz |
| 3 · 21 Ara | Claude Code | "… alakasız metinler olan ve barkod kısmını çektiğimde … yeşil oluyor sadece içindekiler kısmı yazan yere yorum yapsın …" | "İçindekiler" başlığını arayan kural ve uygulama içi kamera | İlk sürüm her yazıyı içindekiler sanıyordu | "Bulunamadı" ile "uygun" aynı şey değildir |
| 3 · 21–22 Ara | Claude Code | "domuz kaynaklı hiçbir bileşen içermez yazıyor pakette fakat uygun değildir olarak gösteriyor … kelime kelime sonra eşleşenlerle cümle cümle bir analiz yapsın …" | "İçermez" cümlelerini okuyan analiz | İncelemede yanlış yeşil veren cümleler çıktı, testlerle düzeltildi | Kelime aramak yetmez, cümlenin olumsuz olup olmadığına da bakılır |
| 3 · 22 Ara | Claude Code | "türkçe de okey fakat altında ingilizce doesnt contain any pork derivatives yazıyor …" | İngilizce beyanların tanınması, oturumun hatırlanması | Türkçe için yazılan kural İngilizcede çalışmıyordu | İngilizcede olumsuzluk maddeden önce, Türkçede sonra gelir |
| 3 · 22–23 Ara | Claude Code | "… ingilizceyi de bi önceki adımdaki gibi analiz et … emin olmadığı yerde ingilizceyi türkçeye çevir ve tekrardan analiz et" | Barkod okutma, Open Food Facts sorgusu, telefonda çeviri | İnternet yokken neden yazılmıyordu; ayrı uyarı eklendi | API'den gelen veri eksik olabilir, her durum için bir ekran gerekir |
| 3 · 23 Ara | Claude Code | "… tek fotoğrafta okumalı kamerayı iyileştirelim kavisi çözmek zorundayız" | Seri çekim, yuvarlak paketi düzleştirme, bozuk harfe tolerans | İlk denemede harfler birbirine giriyordu | Zor bir fikir önce küçük bir deneme ekranında sınanır |
| 3 · 23 Ara | Claude Code | "… etiket fotoğrafı yazıyor onun yerine kullanıcı bir ürün ismi girsin ve o ürün ismiyle gözüksün geçmişte …" | Geçmiş sekmesi, silme, ürün adı penceresi | Etiketten taranan kayıtlar birbirinden ayırt edilemiyordu | Çalışan bir liste, kullanan için yeterince açık olmayabilir |
| 3 · 23 Ara | Claude Code | "firebase sms'siz olsun … telefonun üstünde değil hesabın üzerine yazılsın veriler …" | Firebase ile hesap, eşitleme, açık rıza ve güvenlik kuralları | Doğrulama e-postası spam'e düştü; ekrana uyarı kondu | Gizliliği yalnız uygulama değil, sunucudaki güvenlik kuralı sağlar |
| 3 · 23 Ara | Claude Code | "alt çubukta sekme olarak gözüksün ayrıca bir de kaç yeşil kaç sarı kaç kırmızı ürün tarattı …" | Geçmişte arama, 28 hassasiyet, istatistik, galeriden seçme ve kırpma | Fotoğrafta etiket küçük kalabiliyordu; kırpma istendi | Sayılar saklanmadan, var olan kayıtlardan hesaplanabilir |
| 3 · 24 Ara | Claude Code | "arka plan görevlerini arka plandan çıkar … başarısız olanları analizle ve neden başarısız oluyorsa düzelt" | Sesli okuma ve paylaşma kartı | Seslerin yanlış söylediği kelimeler değiştirildi | Hata tekrarlanıyorsa yeniden denemek yerine nedeni aranır |
| 3 · 25 Ara | Claude Code | "başla fakat tema değişiminde sadece renkler değişmesin bazı butonlar arayüz felanda değişsin" | Açık tema, coin ve Market, dört tema | Yazı tipleri birbirine çok benziyordu, altı farklı tarzla değiştirildi | Renkler tek yerde durunca bütün ekranlar birlikte değişir |
| 3 · 25 Ara | Claude Code | "dur sesler çok kötü … cümleleri oluşturmaya başlamadan önce sesleri bana sor ona göre cümleleri hazırla" | On iki yeni ses karakteri | Hazır sese efekt ekleyerek yapılan ilk Robot ve Peri geri çevrildi | Büyük üretimden önce küçük bir örnek onaylanır |
| 3 · 26 Ara | Claude Code | "… eti karam çikolata barkodu tarattım ve geçmişe kaydederken harfleri rusça olarak kaydetti bu sorunu çöz" | Türkçe adı önceleyen düzeltme ve 738 gerçek kaydın taranması | Besin tablosunu içindekiler sanan ve yanlış yeşil verebilen durumlar bulundu | Bir hata, aynı türden başka hataların işaretidir |
| 3 · 26 Ara | Claude Code | "başka ikonlar üret" | Kurulumlu tanıtım ve on ikon seçeneği | İlk dört ikon beğenilmedi | Seçenekleri yan yana görmek isteği netleştirir |
| 3 · 26 Ara | Claude Code | "şimdi projeyi ve teslim dosyasını bu iki dosyaya göre … hazırla …" | README, AGENTS.md, bu günlük, ekran görüntüleri, SPEC v1.31 | Google ile girişin başka bilgisayarda derlenince çalışmadığı K1'de yazmıyordu; K22 olarak ayrıldı | Belge, uygulamayı ilk kez açan birinin gözüyle denetlenir |
| 3 · 26 Ara | Claude Code | "… bilgisayarımda bir ios emülatör kurabiliyorsan kur ve iosta da testleri yap bunlara göre de dosyaları tekrar oluştur" | iOS projesinin eksik ayarları, cihazda çalışan otomatik test, GitHub'ın Mac'inde iPhone simülatörü denemesi | iPhone simülatörü Windows'a kurulamıyor; "iOS kodu hazır" cümlesi yanlıştı, etiket okuma modeli eksikti | Denenmemiş bir platform için "hazır" denmez |

## Proje 4. hafta (28 Aralık 2026 – 3 Ocak 2027)

| Hafta | Araç | Verilen istem (prompt) | AI'ın ürettiği | Düzeltilmesi gereken | Öğrenilen |
| --- | --- | --- | --- | --- | --- |
| 4 · 30 Ara | Claude Code | "hocayı davet et ve düzenli olarak kontrol et …" ve "v2.0 yap ve gönder" | Collaborator daveti, davet kontrolü, teslim sürümü v2.0 | SPEC'in v1.32 numarası teslim formundaki seçeneklerde yoktu | Teslim formu ve kuralları son güne kalmadan okunur |

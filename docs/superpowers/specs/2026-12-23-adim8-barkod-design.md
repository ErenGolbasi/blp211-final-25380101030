# Adım 8 — Barkod + Open Food Facts + İngilizce için çeviri (tasarım)

Durum: taslak, kullanıcı onayı bekliyor (23.12.2026).

## Amaç
"Barkod okut" → kamera barkodu okur → Open Food Facts'ten ürün gelir → aynı kural motoru →
Sonuç. **K4** ve **K5** geçer.

## Kullanıcının kararları
- Türkçe de İngilizce de değerlendirilir; İngilizce metin 6c'deki gibi analiz edilir ve uygunsa
  yeşil verilir.
- Emin olunamayan yerde İngilizce Türkçeye çevrilip yeniden analiz edilir.
- Çeviri yolu: **Google ML Kit cihaz içi çeviri** (sözlükle kelime çevirisi seçilmedi).

## Bulgu
K4'teki örnek barkod (8690504158912) kayıtlı; `lang: en`, Türkçe içindekiler yok, İngilizce var;
`allergens_tags`: gluten, milk, nuts, peanuts, soybeans; `traces_tags`: gluten, nuts, peanuts.

## Akış
1. Barkod ekranı: tam ekran kamera (`mobile_scanner`), mor çerçeve, "Barkodu çerçeveye alın",
   geri. İlk okunan EAN/UPC kodunda tarama durur, "Ürün aranıyor…" görünür. İzin reddi: etiket
   kamerasındaki mesaj. "Örnek barkodu oku" kalkar.
2. Sorgu: `GET https://world.openfoodfacts.org/api/v2/product/{barkod}.json`, yalnız
   `product_name, lang, ingredients_text, ingredients_text_tr, ingredients_text_en,
   allergens_tags, traces_tags`. 8 sn zaman aşımı.
   User-Agent: `Okibi/1.0`; iletişim adresi koda yazılmaz, kullanıcı isterse derlerken kendisi
   verir (`--dart-define=OFF_CONTACT=…`), o zaman `Okibi/1.0 (adres)` olur.
3. Ürün yok / internet yok / zaman aşımı / bozuk yanıt → "Ürün bulunamadı, etiketi fotoğraflayın",
   ana kabuğa dönülür; uygulama kapanmaz.
4. Değerlendirme (metinlerin başına "İçindekiler: " eklenir):
   - Türkçe metin (`_tr`, ya da `lang == tr` iken genel metin) → motor.
   - İngilizce metin (`_en`, ya da `lang == en` iken genel metin) → **iki kez**: kendisi
     (İngilizce sözlük) ve Türkçe çevirisi. (Claude'un kararı: uygulama nerede emin olmadığını
     güvenilir biçimde bilemez; bu yüzden İngilizcede her zaman ikisi de yapılır.)
   - `allergens_tags` → kesin bulgu, `traces_tags` → "içerebilir" bulgusu (yalnız seçili
     hassasiyetler).
   - Sonuç: bulguların birleşimi, en kötü renk. Çeviri yalnız bulgu ekler, silmez.
5. Yeşil yalnızca: Türkçe ya da İngilizce metin var **ve** yapılan bütün kontroller temiz.
   - İngilizce var ama çeviri yapılamadı → en fazla sarı ("Çeviri yapılamadı").
   - Yalnız başka dilde metin → en fazla sarı, etiket fotoğrafı önerilir.
   - Ne metin ne etiket → "Ürün bulunamadı, etiketi fotoğraflayın".

## Etiket eşlemesi
| Open Food Facts | Okibi |
|---|---|
| en:gluten | gluten |
| en:milk | lactose, vegan |
| en:eggs | egg, vegan |
| en:peanuts | peanut |
| en:nuts | tree_nuts |
| en:soybeans | soy |
| en:sesame-seeds | sesame |
| en:fish, en:crustaceans, en:molluscs | fish_shellfish, vegan, vegetarian |
| en:mustard, en:celery | mustard_celery |
| en:sulphur-dioxide-and-sulphites | sulfite |

Helal, azo boya ve MSG için etiket yoktur; yalnız metne bakılır.

## Çeviri (`google_mlkit_translation`)
- Cihazda çalışır; metin dışarı gönderilmez. Türkçe dil paketi ilk gerektiğinde bir kez indirilir
  (yaklaşık 30 MB, mobil veride de; ekranda yazar — Claude'un kararı).
- Arayüz arkasında (`Translator`), testte sahtesi kullanılır.
- Google'ın kullanım şartı: çeviri kullanılan ekranda Google Çeviri atfı gösterilir (tam biçimi
  uygulama sırasında atıf kurallarından alınır).
- Çeviri kalitesi "günlük metin" düzeyindedir; bu yüzden yalnız ek bulgu kaynağıdır.
- Yalnız barkod yolunda kullanılır; etiket taraması değişmez.

## Sonuç ekranı
Ürün adı, renk kartı, nedenler (etiketten gelenler "Open Food Facts alerjen bilgisi" diye yazılır),
"Etikete göre içermiyor", "Kaynak: Open Food Facts", "Veriler gönüllülerce girilir, ambalajı
kontrol edin"; İngilizce varsa "İngilizce metin Google çevirisiyle de kontrol edildi".

## SPEC 1.5 değişiklikleri
`google_mlkit_translation` paketi; §2.3 ve §6 (barkod İngilizce metni çevrilir, yeşil kuralı);
§8: çeviri de eğitilmiş bir modeldir, OCR ile birlikte hocaya sorulacak; değişiklik günlüğü.

## Diğer
- Paketler: `mobile_scanner`, `http`, `google_mlkit_translation`.
- `INTERNET` izni ana manifeste açıkça yazılır; derlenen APK'nın izinleri yine kontrol edilir.
- KVKK notu: barkod numarası Open Food Facts'e gider; dil paketi Google'dan iner.
- Geçmişe kayıt Adım 9'da; `en.json` sözlüğü yok.

## Testler
Sahte HTTP istemcisi ve sahte çevirmen ile: Türkçe ürün; İngilizce ürün (iki geçiş, çeviri ek
bulgusu); temiz İngilizce → yeşil; çeviri hatası → sarı; yabancı dil → yeşil değil; etiket
eşlemesi; ürün yok / internet yok / zaman aşımı → K5 mesajı. K4 telefonda örnek barkodla denenir.

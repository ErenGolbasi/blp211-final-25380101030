# Adım 6c — "içermez" için cümle analizi (kısa tasarım)

Durum: onaylandı (22.12.2026).

## Neden
"Domuz kaynaklı hiçbir bileşen içermez" yazan paket helal için kırmızı çıktı. Aynı hata:
"alkol ihtiva etmez", "domuz yağı kullanılmamıştır", "gluten, laktoz ve yumurta içermez".

## Kullanıcının kararı
- A yolu: önce kelime eşleşmesi, sonra cümle analizi.
- Aynı cümlede virgülle ayrılanlar da analiz edilsin; cümlenin "içermez" dediği her şey
  "içermez" olarak gösterilsin.

## Yaklaşımlar
- **A (seçilen):** kelime, sonra cümle.
- A + bağ kurulamayanlar sarı: seçilmedi.
- "içermez" geçen her cümlede her şeyi silmek: liste ile uyarı noktasız birleşince yanlış yeşil.

## Tasarım
1. **Kelime aşaması:** bugünkü gibi.
2. **Cümle aşaması:** cümlede olumsuzluk ifadesi varsa (içermez, içermemektedir, ihtiva etmez,
   kullanılmamıştır, kullanılmaz, bulunmaz, bulunmamaktadır, yoktur):
   - **Ayrı uyarı cümlesi** (cümlede "İçindekiler" ve "%" yok): olumsuzluk ifadesinden önceki,
     virgül ve "ve/veya" ile ayrılan her madde "içermez" sayılır.
   - **İçindekiler listesiyle birleşmiş cümle:** yalnızca olumsuzluğa doğrudan bağlı kelimeler
     sayılır ("domuz kaynaklı hiçbir bileşen", "gluten ve laktoz"); virgülün ötesine geçilmez.
     Genel kelimeler (katkı, madde, bileşen) ancak "kaynaklı / türevi" ile birlikte
     bağ sayılır ("hiçbir" bağ kurmaz): "tereyağı katkı maddesi içermez" kırmızı kalır.
3. Aynı madde listede ayrıca gerçek içerik olarak geçiyorsa o eşleşme kalır (kırmızı).
4. Kısaltma noktaları ("bitk.", "vb.", "vs.", "min.", "max.") cümle bölmez; yoksa listenin
   devamı ayrı uyarı cümlesi sanılır.
5. **Sonuç ekranı:** "Etikete göre içermiyor" başlığı altında uyarıdaki maddeler tek tek
   ("Domuz içermez"). Seçili hassasiyetlerden bağımsız; sözlükte olmayan bilinen beyan adları (koruyucu gibi) da yazılır.
   Rengi etkilemez; üreticinin beyanıdır, uygulama doğrulamaz.
6. SPEC 1.3: §3 Sonuç ekranı ve §6 renk kuralı güncellenir, değişiklik günlüğüne yazılır.

## Plan yazarken netleşen (Claude'un kararı)
Geriye yürüyüş yalnızca **tanıdığı** kelimelerden geçer: sözlük maddeleri, beyan adları (koruyucu,
katkı, madde, trans yağ…), bağlaçlar ve "kaynaklı / türevi"; "hiçbir / hiç / şekilde" atlanır ama
bağ sayılmaz. Tanımadığı kelimede durur, yani o maddeler olumsuz sayılmaz (temkinli taraf).
Bir sözlük maddesinden hemen sonra bağlaç, virgül ya da bağ kelimesi gelmeden başka bir ad
geliyorsa ("tereyağı koruyucu içermez") madde olumsuz sayılmaz.

## Beklenen sonuçlar (testler)
| Metin | Sonuç |
|---|---|
| Domuz kaynaklı hiçbir bileşen içermez. | yeşil |
| Gluten, laktoz ve yumurta içermez. | yeşil |
| Alkol ihtiva etmez. / Domuz yağı kullanılmamıştır. | yeşil |
| İçindekiler: süt tozu, şeker, koruyucu içermez | kırmızı |
| İçindekiler: şeker, süt tozu. Koruyucu içermez. | kırmızı |
| İçindekiler: tereyağı katkı maddesi içermez | kırmızı |
| İçindekiler: un (bitk. yağ), süt tozu, koruyucu içermez | kırmızı |

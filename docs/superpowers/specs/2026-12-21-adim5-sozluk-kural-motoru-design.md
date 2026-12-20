# Adım 5 — Sözlük ve kural motoru (tasarım)

Durum: onaylandı (21.12.2026). Okuyucu kontrolünden geçti.

## Amaç ve neden
Okibi'nin kalbi. İçindekiler metnini (ileride OCR ya da Open Food Facts'ten gelecek) kullanıcının
profilde seçtiği hassasiyetlerle karşılaştırıp **yeşil / sarı / kırmızı** ve nedenlerini verir.
Kararı yapay zeka değil sözlük ve kurallar verir; aynı metin + aynı seçimler → hep aynı sonuç
(SPEC §6). Öğrenci bunu sunumda satır satır anlatabilmeli; bu yüzden sözlük okunabilir kalmalı.

## Hedefler
- `assets/dictionary/tr.json`: 15 hassasiyet (SPEC §5) için kesin kelimeler, E kodları,
  şüpheli kelimeler, istisnalar, kısa açıklama.
- `lib/services/analyzer.dart`: deterministik, `flutter test` ile kapsanmış motor.
- PLAN'daki dört örnek testten geçer: buğday unu → kırmızı; "eser miktarda süt içerebilir" →
  sarı (laktoz); "glutensiz" → yeşil; kısa/bozuk metin → sarı.
- Geliştirme için "metin yapıştır ve analiz et" sayfası.

## Hedef olmayanlar
- OCR, barkod, gerçek Sonuç ekranı, geçmiş kaydı (Adım 6–9). Bu adımda Etiket tara / Barkod
  düğmeleri örnek sonucu göstermeye devam eder.
- Yapay zeka açıklaması (Adım 11 sonrasına ertelendi; bkz. SPEC §8).
- `en.json` (yapı buna açık, içerik yok).

## Anti-hedefler
- Kırmızının "kesin değil" bir şey için çıkması (kırmızı = kesin eşleşme).
- Kullanıcının seçmediği bir hassasiyet yüzünden renk değişmesi.
- Sözlüğün okunamaz düzenli ifadelerle dolması.

## Kısıtlar
- Yeni paket yok (JSON için `dart:convert`, varlık için `rootBundle`).
- Kimlikler Adım 4'teki sabit kimliklerle aynı: gluten, lactose, egg, peanut, tree_nuts, soy,
  sesame, fish_shellfish, mustard_celery, sulfite, vegan, vegetarian, halal, azo_dyes, msg.
- Ekran yazıları `AppStrings`'te; motor dilden bağımsız yapılar döndürür.

## Yaklaşımlar
- **A) Kelime başı eşleşme + istisnalar + olumsuzluk kontrolü — kullanıcı seçti.** Türkçe ekleri
  ("sütlü", "yumurtalı") yakalar, sözlük sade kelime listesi kalır.
- B) Sözlükte her kelime için düzenli ifade: daha hassas ama okunması/anlatması zor.
- C) Yalnızca tam kelime: ekli kelimeleri kaçırır; elendi.

## Kullanıcının verdiği kararlar
- Kaynağı belli olmayan maddeler **sarı** (ör. helal için "jelatin", vegan için E471, gluten için
  yalnızca "un"). Gerçekten kesin olanlar (ör. "domuz jelatini", "buğday unu") kırmızı.
- Eşleştirme yöntemi A.

## Tasarım

### Sözlük biçimi (`assets/dictionary/tr.json`)
```json
{
  "language": "tr",
  "traceWords": ["içerebil", "eser miktar", "bulunabil", "iz miktar"],
  "negationWords": ["içermez", "içermemektedir", "içermeyen", "yoktur", "bulunmaz", "bulunmamaktadır"],
  "negationSuffixes": ["siz", "sız", "suz", "süz"],
  "sensitivities": [
    {
      "id": "gluten",
      "description": "gluten içerir",
      "keywords": ["buğday", "arpa", "çavdar", "yulaf", "gluten", "irmik", "bulgur", "malt", "kavılca", "seitan"],
      "eCodes": [],
      "suspicious": ["un", "nişasta", "kepek"],
      "exceptions": ["maltodekstrin", "maltitol", "maltoz"]
    }
  ]
}
```
- `traceWords` çok kelimeli olabilir; kelime başı kuralıyla eşleşir ("içerebilir",
  "içerebilmektedir").
- `negationWords` **tam kelime** eşleşir ("içermektedir" olumsuz değildir, bu yüzden önek yok).
- `exceptions`: bu kelimelerle başlayan metin kelimeleri o hassasiyet için eşleşme sayılmaz
  (ör. laktozda "sütun"). Çok kelimeli istisna, aynı yerdeki çok kelimeli eşleşmeyi iptal eder.
- E kodları sözlükte "e471" biçiminde yazılır.
- Ekranda görünen adlar sözlükte değil `AppStrings.sensitivities`'te kalır. Bir test, sözlükteki
  kimliklerin `AppStrings.sensitivities` kimlikleriyle birebir aynı olduğunu doğrular.
- İçerik taslağını Claude hazırlar (kaynak: Türk Gıda Kodeksi Etiketleme Yönetmeliği alerjen
  listesi, E kodu listeleri); kullanıcı kaynaklarla bir kez kontrol eder (PLAN §4.6).

### Motor adımları
1. **Hazırla:** Türkçe küçük harf (İ→i, I→ı, sonra `toLowerCase`), satır sonları boşluk olur,
   fazla boşluk silinir. E kodları birleştirilir: "E 471", "E-471", "e471" → `e471`.
   Metnin tamamı aranır ("İçindekiler:" öncesi atılmaz — alerjen uyarısı başta olabilir; Claude'un
   kararı, PLAN §4.5'ten küçük sapma).
2. **Böl:** cümleler `. ; ! ?` ve satır sonuyla; cümle içinde bölümler virgülle; bölümler
   kelimelere (harf/rakam dizileri). Her kelimenin Türkçe harfsiz kopyası da tutulur
   (ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u). **Eşleştirme harfsiz kopyalar üzerinde yapılır**
   (sözlük kelimeleri de harfsizleştirilir); ekranda orijinal kelimeler gösterilir.
3. **Eşleştir** (yalnızca seçili hassasiyetler, sözlük sırasıyla): k kelimelik bir sözlük
   ifadesi, art arda k metin kelimesinde her sözlük kelimesi ilgili metin kelimesinin başıysa
   eşleşir. Her hassasiyette **en uzun ifade önce** denenir (kesin, sonra şüpheli); eşleşen
   kelimeler o hassasiyet için "kullanıldı" sayılır ve daha kısa ifadelerle tekrar eşleşmez.
   E kodları: metin kelimesi koddan oluşuyorsa ya da kodun ardından yalnızca harf geliyorsa
   eşleşir (`e471`, `e471i`, `e150a` evet; `e4710` hayır). Hazırlıktaki birleştirme
   "E-471, E-472" gibi listelerde her kodu ayrı ayrı birleştirir.
4. **Ele:**
   - İstisnaya uyan kelimeler atlanır (istisnalar **Türkçe harfli** küçük harf kelimelerle karşılaştırılır; harfsiz kopyayla değil, yoksa "sütün" gibi kelimeler "sütun" istisnasına takılır).
   - Kelimeden **önce** gelen olumsuzluk ("içermez: süt") kapsam dışı (Claude'un kararı;
     sonuç kırmızı kalır, yani temkinli tarafta hata).
   - Olumsuzluk: eşleşen son kelime "sözlük kelimesi + negationSuffix" ile başlıyorsa
     ("glutensiz", "laktozsuz") ya da aynı virgül bölümünde eşleşmeden sonraki en fazla 3
     kelime gezilirken `negationWords`'ten biri bulunursa ("gluten içermez", "gluten ve laktoz
     içermez") → eşleşme yok sayılır. Gezerken araya yalnızca bağlaç (ve, veya, ile) ya da başka
     bir alerjen ifadesi girebilir (aynı hassasiyetin ifadesi; bağlaçtan sonra herhangi bir
     hassasiyetinki); başka kelime girerse olumsuzluk başka şeyi kapsar ("süt tozu, koruyucu
     içermez" → süt kırmızı kalır). "Buğday unu içerir, süt içermez" → buğday kırmızı kalır (virgül sınırı).
   - Bir kelime aynı hassasiyet için zaten kesin eşleşmenin içindeyse şüpheli olarak tekrar
     sayılmaz ("domuz jelatini" → yalnız kesin bulgu).
5. **Tür ver:** kesin kelime/E kodu → `definite`; ama eşleşme bir **içerebilir bölgesinde**
   ise → `trace`. Şüpheli kelime → `suspicious` (bölgede olsa da suspicious).
   İçerebilir bölgesi (Claude'un kararı, kırmızının kesinliğini korumak için):
   - Normalde: içinde `traceWord` geçen cümlede, ilk uyarı kelimesinin **satırının başından**
     cümle sonuna kadar ("Süt, fındık içerebilir." → ikisi de sarı; "Buğday unu, şeker\nEser
     miktarda süt içerebilir" → buğday kırmızı, süt sarı). Satır numarası, satır sonları
     boşluğa çevrilmeden önce her kelimeye yazılır.
   - Cümlede "içindekiler" de geçiyorsa (nokta olmadığı için liste ve uyarı birleşmiş): yalnızca
     ilk `traceWord`'ün bulunduğu virgül bölümünden cümle sonuna kadar.
     "İçindekiler: buğday unu, şeker, eser miktarda süt içerebilir" → buğday kırmızı, süt sarı.
6. **Renk:** herhangi bir `definite` → kırmızı; yoksa `trace` veya `suspicious` ya da metin
   okunamaz → sarı; yoksa yeşil. Okunamaz = hazırlanmış metnin tamamında 3'ten az kelime
   **veya** 10'dan az harf. Kısa metinde kesin eşleşme varsa yine kırmızı. Okunamazlık
   kontrolü hassasiyet seçilmemiş olsa da yapılır (boş metin → sarı).
7. **Sıra:** bulgular hassasiyet sırası, sonra metindeki konum sırasıyla; aynı hassasiyet + aynı
   kelime tekrar ederse tek bulgu.

### Kod yapısı
- `lib/models/result_status.dart`: `ResultStatus {safe, caution, danger}` buraya taşınır;
  `result_card.dart` buradan alır.
- `lib/models/dictionary.dart`: `Dictionary` ve `SensitivityRule` + `fromJson`.
- `lib/models/analysis.dart`: `FindingKind {definite, trace, suspicious}`,
  `Finding(sensitivityId, kind, matchedText)`,
  `AnalysisResult(status, findings, unreadable, noSensitivitiesSelected)`.
- `lib/services/analyzer.dart`: `Analyzer(Dictionary)`; `AnalysisResult analyze(String text,
  Set<String> selectedIds)`. Saf Dart, Flutter'a bağlı değil.
- `lib/services/dictionary_loader.dart`: `rootBundle` ile `tr.json`'u bir kez okuyup önbellekler.
- Neden metinleri `AppStrings`'te, bulgudan cümle kuran yardımcıyla:
  - definite: "Buğday unu: gluten içerir." (ilk harf büyük + sözlükteki `description`)
  - trace: "Süt: eser miktarda bulunabilir (Laktoz)."
  - suspicious: "Jelatin: kaynağı belirtilmemiş, Helal için uygun olmayabilir."
  - unreadable: "Metin okunamadı ya da çok kısa, etiketi yeniden çekin."
- Hiç hassasiyet seçilmemişse (ve metin okunabiliyorsa): yeşil,
  `noSensitivitiesSelected = true`; ekranda `AppStrings.noSensitivitiesSelected`
  ("Profilde hassasiyet seçilmedi") yazar.
- Bu belge, PLAN §4.5'teki kuralların yerini alır; çelişkide bu belge geçerlidir.

### Geliştirme deneme sayfası
- `lib/screens/dev_analyze_screen.dart`: çok satırlı metin kutusu + "Analiz et" düğmesi;
  giriş yapan hesabın kayıtlı seçimleriyle (`ProfileStore`) analiz eder, sonucu `ResultCard` ve
  neden listesiyle gösterir.
- Ana sayfada yalnızca `kDebugMode` iken görünen "Metni dene (geliştirme)" düğmesiyle açılır;
  release APK'da hiç görünmez. Adım 12'de dosya tamamen silinir.

## Testler (`test/analyzer_test.dart`, gerçek `tr.json` dosyadan okunur)
- buğday unu → kırmızı, bulgu "buğday unu"/gluten (K3'ün motor kısmı).
- "Eser miktarda süt içerebilir." + laktoz → sarı, trace.
- "glutensiz", "Gluten içermez", "gluten ve laktoz içermez" → yeşil.
- "Buğday unu içerir, süt içermez." + gluten → kırmızı.
- Kısa/bozuk metin ("x1", "") → sarı, unreadable.
- "sütlü çikolata" laktoz → kırmızı; "sütun" → yeşil.
- Harfsiz OCR: "BUGDAY UNU", "SUT TOZU" → kırmızı.
- E kodu: "E 471" vegan → sarı; "E-102" azo_dyes → kırmızı; "E621" msg → kırmızı.
- Seçilmemiş hassasiyet rengi değiştirmez (buğday unu, yalnız laktoz seçili → yeşil).
- "domuz jelatini" helal → tek kesin bulgu; "jelatin" helal → sarı.
- "Süt, fındık içerebilir." laktoz → sarı; "İçindekiler: buğday unu, şeker, eser miktarda süt
  içerebilir" gluten+laktoz → kırmızı, buğday definite, süt trace.
- "E-471, E-472" vegan → iki ayrı bulgu; "e4710" → eşleşmez.
- Boş metin, hassasiyet yok → sarı/unreadable; okunur metin, hassasiyet yok → yeşil +
  noSensitivitiesSelected.
- Aynı girdi iki kez → eşit sonuç (determinizm).
- Sözlük kimlikleri = `AppStrings.sensitivities` kimlikleri; her hassasiyetin en az bir
  kelimesi veya E kodu var.

## Son inceleme değişiklikleri (21.12.2026)
- C1: olumsuzluk penceresi yalnızca bağlaç/alerjen ifadeleri üzerinden geçer.
- C2: istisnalar Türkçe harfli karşılaştırılır.
- I1: önek çakışması istisnaları (salamura, baldo, balzamik, hindiba, arpacık, hindistan cevizi
  süt, kakao tereyağ).
- I2: "tesis", "aynı hat", "üretim hatt" iz uyarısı kelimeleri (çapraz bulaşma).
- I3: iz bölgesi, "içindekiler" yoksa uyarının satırından başlar.
- M1: belirtilmiş kaynaklı un (mısır, pirinç, nohut, patates, karabuğday) ve lesitin
  (soya/ayçiçek) istisnaları.

## Kurucuya bırakılanlar
- Sözlük içeriğinin ilk taslağı (yukarıdaki kurallara göre, kaynaklara dayanarak).
- Sınıf içi yardımcı fonksiyonların bölünmesi, deneme sayfasının görünüşü.

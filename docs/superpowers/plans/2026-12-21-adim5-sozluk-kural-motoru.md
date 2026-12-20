# Adım 5 — Sözlük ve kural motoru Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** İçindekiler metnini seçili hassasiyetlerle karşılaştırıp yeşil/sarı/kırmızı ve bulguları veren deterministik motor + Türkçe sözlük + geliştirme deneme sayfası.

**Architecture:** `tr.json` → `Dictionary` modeli → saf Dart `Analyzer.analyze(text, selectedIds)` → `AnalysisResult`. Neden cümleleri `AppStrings`'te kurulur. Deneme sayfası yalnızca `kDebugMode`'da Ana sayfadan açılır.

**Tech Stack:** Flutter 3.47 / Dart 3.13, `dart:convert`, `rootBundle`, `flutter_test`. Yeni paket yok.

**Spec:** `docs/superpowers/specs/2026-12-21-adim5-sozluk-kural-motoru-design.md` (PLAN §4.5'in yerini alır).

## Global Constraints

- Yeni paket eklenmez; provider/riverpod yok; StatefulWidget + setState.
- Kimlikler: gluten, lactose, egg, peanut, tree_nuts, soy, sesame, fish_shellfish, mustard_celery, sulfite, vegan, vegetarian, halal, azo_dyes, msg (Adım 4 ile aynı, aynı sıra).
- Tanımlayıcılar İngilizce; ekran yazıları ve kod yorumları Türkçe; ekran yazıları yalnızca `lib/app_strings.dart`'ta.
- Kırmızı = yalnızca kesin eşleşme. Kaynağı belli olmayan madde = sarı.
- Aynı metin + aynı seçimler → her zaman eşit sonuç.
- Türkçe küçük harf: önce İ→i, I→ı, sonra `toLowerCase()`. Harfsizleştirme: ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u.
- Okunamaz = hazırlanmış metinde 3'ten az kelime veya 10'dan az harf.
- Kullanıcı Flutter'a yeni başlıyor: kod sade, yorumlar kısa Türkçe, her satır anlatılabilir olmalı.

## Review Focus

1. Satır sonu cümle içinde kırılırsa ("Eser miktarda\nsüt içerebilir.") → hâlâ sarı/trace. Satır sonları önce boşluk olur; cümleler yalnızca `. ; ! ?` ile bölünür (tasarımdaki "satır sonuyla böl" ifadesi 1. adımla çelişiyor; bu plan 1. adımı esas alır). Test: Task 2.
2. Tamamı büyük harf OCR ("İÇİNDEKİLER: BUĞDAY UNU, ŞEKER") → kırmızı. Test: Task 2.
3. Parantez/yüzde yapışık yazım ("un (buğday)", "süt tozu(%2)") → doğru kelimeler eşleşir. Test: Task 2.
4. Aynı madde metinde birkaç kez → tek bulgu. Test: Task 2.
5. Uzun metin (≈5000 karakter) → 200 ms altında biter, hata yok. Test: Task 2.

---

### Task 1: Modeller ve sözlük

**Files:**
- Create: `lib/models/result_status.dart` (`enum ResultStatus { safe, caution, danger }` buraya taşınır)
- Modify: `lib/widgets/result_card.dart` (enum'u buradan siler, `../models/result_status.dart`'ı import edip `export` eder ki eski importlar bozulmasın)
- Create: `lib/models/dictionary.dart`
- Create: `assets/dictionary/tr.json`
- Modify: `pubspec.yaml` (`flutter:` altına `assets: [assets/dictionary/]`)
- Test: `test/dictionary_test.dart`

**Interfaces:**
- Produces:
  - `class SensitivityRule { final String id; final String description; final List<String> keywords; final List<String> eCodes; final List<String> suspicious; final List<String> exceptions; factory SensitivityRule.fromJson(Map<String, dynamic>) }`
  - `class Dictionary { final String language; final String ingredientsMarker; final List<String> traceWords; final List<String> negationWords; final List<String> negationSuffixes; final List<SensitivityRule> sensitivities; factory Dictionary.fromJson(Map<String, dynamic>); factory Dictionary.parse(String jsonText) }`
  - `tr.json` alanları tasarımdaki biçim + `"ingredientsMarker": "içindekiler"`.

- [ ] **Step 1: Failing test** `test/dictionary_test.dart` (dosyayı `File('assets/dictionary/tr.json').readAsStringSync()` ile okur):
  - `'sözlük kimlikleri AppStrings ile aynı sırada'`: `dict.sensitivities.map((s) => s.id).toList()` == `AppStrings.sensitivities.map((s) => s.id).toList()`.
  - `'her hassasiyetin kelimesi veya E kodu var'`: her kural için `keywords.isNotEmpty || eCodes.isNotEmpty`; `description` boş değil.
  - `'E kodları e+rakam biçiminde'`: her kod `RegExp(r'^e\d{3,4}[a-z]?$')` ile eşleşir.
  - `'kelimeler küçük harf ve boşluksuz uçlu'`: her kelime == `trim()` ve İ/I büyük harf içermez.
- [ ] **Step 2:** `flutter test test/dictionary_test.dart` → FAIL (dosya/sınıf yok).
- [ ] **Step 3:** Modelleri ve `tr.json`'u yaz. İçerik taslağı (kaynak: Türk Gıda Kodeksi Etiketleme Yönetmeliği alerjen listesi + E kodu listeleri); tasarımın kurallarına uy:
  - Kelimeler kök hâlinde (kelime başı eşleşir): "süt", "yumurta", "fındık" …; çok kelimeli ifadeler ("yer fıstığı", "domuz jelatini", "peynir altı suyu").
  - Belirsiz kaynaklar `suspicious`: helal → jelatin, e471, e120, aroma vb.; vegan → e471, e472, e422, mono ve digliserit; gluten → un, nişasta, kepek; peanut ve tree_nuts → "fıstık" (tek başına); soy → lesitin, e322.
  - Kesin E kodları: azo_dyes → e102, e104, e110, e122, e124, e129, e151, e155, e180; sulfite → e220–e228; msg → e620–e625; vegan/vegetarian → e120, e441, e542, e904 (vegetarian: e120, e441, e542; vegan ek olarak e901, e904, e913, e966).
  - `exceptions` örnekleri: lactose → "sütun"; gluten → "maltodekstrin", "maltitol", "maltoz"; egg → "yumurtasız" gerekmez (olumsuzluk ekleri halleder).
  - `negationSuffixes`, `negationWords`, `traceWords` tasarımdaki değerler.
- [ ] **Step 4:** `flutter test test/dictionary_test.dart` → PASS; `flutter analyze` → No issues; tüm testler geçer.
- [ ] **Step 5: Commit** `git commit -m "Sözlük modeli ve tr.json taslağı"` (+ Co-Authored-By satırı).

### Task 2: Analyzer

**Files:**
- Create: `lib/models/analysis.dart`
- Create: `lib/services/analyzer.dart`
- Test: `test/analyzer_test.dart`

**Interfaces:**
- Consumes: `Dictionary`, `SensitivityRule` (Task 1), `ResultStatus` (Task 1).
- Produces:
  - `enum FindingKind { definite, trace, suspicious }`
  - `class Finding { final String sensitivityId; final FindingKind kind; final String matchedText; }` — `matchedText` = metindeki orijinal (küçük harfe çevrilmiş) kelimeler, boşlukla birleşik, ör. `'buğday unu'`. `==`/`hashCode` alanlara göre.
  - `class AnalysisResult { final ResultStatus status; final List<Finding> findings; final bool unreadable; final bool noSensitivitiesSelected; }` — `==`/`hashCode` (findings liste eşitliği) determinizm testi için.
  - `class Analyzer { Analyzer(Dictionary dictionary); AnalysisResult analyze(String text, Set<String> selectedIds); }`
  - Yardımcılar (top-level, testlenebilir): `String turkishLower(String s)`, `String foldTurkish(String s)`.

- [ ] **Step 1: Failing tests** `test/analyzer_test.dart` (gerçek `tr.json` dosyadan; `Analyzer a`; `r(text, ids)` kısaltması). Her satır bir test, beklenenler:
  - `'buğday unu'` (`İçindekiler: buğday unu, şeker, tuz.`, {gluten}) → danger; findings içinde `Finding('gluten', definite, 'buğday unu')`.
  - `'Eser miktarda süt içerebilir.'` + şeker, un, kakao cümlesi ({lactose}) → caution; tek bulgu `lactose`/trace/`'süt'`.
  - Olumsuzluk: `'glutensiz kek tozu, şeker, kakao'` ({gluten}) → safe; `'Gluten içermez. Şeker, kakao, tuz.'` → safe; `'Ürün gluten ve laktoz içermez. Şeker, kakao.'` ({gluten, lactose}) → safe.
  - `'Buğday unu içerir, süt içermez.'` ({gluten, lactose}) → danger; gluten definite var, lactose bulgusu yok.
  - `''` ve `'x1'` ({gluten}) → caution, `unreadable == true`.
  - `'sütlü çikolata, şeker, kakao yağı'` ({lactose}) → danger; `'sütun şeklinde paketlenmiş şeker ve tuz'` ({lactose}) → safe.
  - `'BUGDAY UNU, SEKER, TUZ'` ({gluten}) → danger; `'sut tozu, seker, kakao'` ({lactose}) → danger.
  - `'şeker, E 471, kakao, tuz'` ({vegan}) → caution, suspicious `'e471'`; `'şeker, E-102, su, tuz'` ({azo_dyes}) → danger; `'su, tuz, E621, şeker'` ({msg}) → danger.
  - `'Şeker, E-471, E-472, tuz.'` ({vegan}) → iki suspicious bulgu, `'e471'` ve `'e472'` (ikisi de sözlükte vegan şüphelisi); `'kod e4710 şeker tuz'` ({vegan}) → e471 bulgusu yok.
  - `'buğday unu, şeker, tuz'` ({lactose}) → safe.
  - `'domuz jelatini, şeker, su'` ({halal}) → danger, halal bulgusu tam 1 tane (definite); `'jelatin, şeker, su, tuz'` ({halal}) → caution, suspicious.
  - `'Süt, fındık içerebilir. Şeker, kakao.'` ({lactose}) → caution/trace.
  - `'İçindekiler: buğday unu, şeker, eser miktarda süt içerebilir'` ({gluten, lactose}) → danger; gluten definite `'buğday unu'`, lactose trace `'süt'`.
  - `''` ({}) → caution unreadable; `'şeker, kakao, tuz, su'` ({}) → safe, `noSensitivitiesSelected == true`.
  - Determinizm: aynı girdi iki kez → `equals`.
  - Review Focus: `'Şeker, kakao. Eser miktarda\nsüt içerebilir.'` ({lactose}) → caution/trace; `'İÇİNDEKİLER: BUĞDAY UNU, ŞEKER'` ({gluten}) → danger; `'un (buğday), süt tozu(%2), şeker'` ({gluten, lactose}) → danger, gluten definite `'buğday'`, en az bir lactose definite bulgusu (matchedText `'süt'` ile başlar); `'süt, şeker, süt tozu, süt'` ({lactose}) → aynı `matchedText` tekrar etmez; 5000 karakterlik tekrar metni `Stopwatch` ile < 200 ms.
- [ ] **Step 2:** `flutter test test/analyzer_test.dart` → FAIL.
- [ ] **Step 3:** `analyze` algoritması — tasarım "Motor adımları" 1–7'yi uygula, şu netleştirmelerle:
  1. `turkishLower` → satır sonları ve sekmeler boşluk → `RegExp(r'\be[\s\-]?(\d{3,4}[a-z]?)\b')` ile `e$1` → fazla boşluk tek boşluk.
  2. Cümleler `RegExp(r'[.;!?]')` ile; cümle içinde bölümler `,` ile; kelimeler `RegExp(r'[0-9a-zçğıöşü]+')` eşleşmeleri. Her kelime için `(original, folded, sentenceIndex, segmentIndex)`.
  3. Okunamaz: toplam kelime < 3 veya harf (`[a-zçğıöşü]`) sayısı < 10.
  4. Seçili her kural için (sözlük sırasıyla): ifadeleri (keywords + suspicious, harfsiz, kelimelere bölünmüş) uzunluğa göre azalan sırada dene; eşitlikte keywords önce. İfade, art arda kelimelerde her ifade kelimesi metin kelimesinin başıysa, kelimeler aynı cümledeyse ve hiçbiri bu kural için kullanılmamışsa eşleşir. İstisna: metin kelimesi (harfsiz) bir istisnayla başlıyorsa eşleşme yok. Olumsuzluk: son metin kelimesi `ifadeSonKelimesi + suffix` ile başlıyorsa veya aynı bölümde sonraki ≤3 kelimeden biri `negationWords` (harfsiz, tam) ise yok say. E kodları: `RegExp('^${code}[a-z]*\$')`.
  5. Tür: suspicious listeden → suspicious; aksi hâlde içerebilir bölgesinde → trace, değilse definite. Bölge: cümlede bir traceWord eşleşiyorsa (kelime başı kuralı) cümlenin tamamı; cümlede `ingredientsMarker` de eşleşiyorsa yalnızca ilk traceWord'ün bölüm indeksinden cümle sonuna.
  6. Aynı (sensitivityId, kind, matchedText) bir kez; sıra: kural sırası, sonra metindeki ilk konum.
  7. Durum: definite varsa danger; yoksa bulgu varsa veya unreadable ise caution; yoksa safe. `noSensitivitiesSelected = selectedIds.isEmpty && !unreadable`.
- [ ] **Step 4:** `flutter test` → tüm testler PASS; `flutter analyze` temiz. Bir sözlük kelimesi testi geçirmiyorsa `tr.json`'u düzelt (testi değil).
- [ ] **Step 5: Commit** `git commit -m "Kural motoru ve testleri"`.

### Task 3: Neden metinleri, sözlük yükleyici, deneme sayfası

**Files:**
- Modify: `lib/app_strings.dart` (yeni yazılar + `describeFinding`)
- Create: `lib/services/dictionary_loader.dart`
- Create: `lib/screens/dev_analyze_screen.dart`
- Modify: `lib/screens/home_tab.dart` (yalnızca `kDebugMode`'da görünen düğme)
- Test: `test/dev_analyze_test.dart`, `test/analyzer_test.dart` (describeFinding testleri)

**Interfaces:**
- Consumes: `Analyzer`, `Finding`, `FindingKind`, `AnalysisResult`, `Dictionary.parse` (Task 1–2), `ProfileStore.instance.load(userId)`, `AuthService.instance.currentUser`, `ResultCard(status, title, detail)`.
- Produces:
  - `AppStrings.describeFinding(Finding f, String description)` → String:
    - definite: `'Buğday unu: gluten içerir.'` (matchedText ilk harfi Türkçe büyük — i→İ, ı→I — + `': $description.'`)
    - trace: `'Süt: eser miktarda bulunabilir (Laktoz).'`
    - suspicious: `'Jelatin: kaynağı belirtilmemiş, Helal için uygun olmayabilir.'`
    (Türkçe ad `AppStrings.sensitivities`'ten kimlikle bulunur.)
  - `AppStrings.unreadableText = 'Metin okunamadı ya da çok kısa, etiketi yeniden çekin.'`, `noSensitivitiesSelected = 'Profilde hassasiyet seçilmedi'`, `devTryText = 'Metni dene (geliştirme)'`, `analyze = 'Analiz et'`, `pasteIngredients = 'İçindekiler metnini yapıştırın'`, `resultSafe = 'Uygun görünüyor'`, `resultCaution = 'Dikkat'`, `resultDanger = 'Uygun değil'`.
  - `class DictionaryLoader { static Future<Dictionary> load() }` — `rootBundle.loadString('assets/dictionary/tr.json')`, sonucu statik alanda önbellekler.
  - `class DevAnalyzeScreen extends StatefulWidget` — `TextField` (çok satır), `FilledButton(AppStrings.analyze)`; basınca seçimleri yükler, analiz eder, `ResultCard` (status, başlık resultSafe/Caution/Danger, detail: bulgu cümleleri alt alta; unreadable ise `unreadableText`, noSensitivitiesSelected ise o yazı) gösterir. Hata → `AppStrings.unexpectedError`.

- [ ] **Step 1: Failing tests**
  - `analyzer_test.dart`: `describeFinding(Finding('gluten', definite, 'buğday unu'), 'gluten içerir') == 'Buğday unu: gluten içerir.'`; trace `'süt'`/lactose → `'Süt: eser miktarda bulunabilir (Laktoz).'`; suspicious `'jelatin'`/halal → `'Jelatin: kaynağı belirtilmemiş, Helal için uygun olmayabilir.'`; `'ıhlamur'` definite → `'Ihlamur: …'`, `'irmik'` → `'İrmik: …'`.
  - `dev_analyze_test.dart` (setUp: InMemory store'lar; `test1` kayıt+giriş; `ProfileStore.instance.save(id, {'gluten'})`; `TestDefaultBinaryMessenger` gerekmez — `DictionaryLoader` testte `rootBundle` ile `pubspec` varlığını okur): `DevAnalyzeScreen` aç, `'İçindekiler: buğday unu, şeker, tuz.'` yaz, Analiz et, `pumpAndSettle` → `find.text(AppStrings.resultDanger)` ve `find.textContaining('Buğday unu: gluten içerir.')` bulunur.
- [ ] **Step 2:** testler FAIL.
- [ ] **Step 3:** Kodu yaz. Ana sayfada düğme: `if (kDebugMode) ...[SizedBox(height: 12), TextButton.icon(icon: Icon(Icons.science_outlined), label: Text(AppStrings.devTryText), onPressed: push DevAnalyzeScreen)]` (`import 'package:flutter/foundation.dart'`).
- [ ] **Step 4:** `flutter test` tümü PASS, `flutter analyze` temiz.
- [ ] **Step 5:** CLAUDE.md "Current state"ı güncelle (Adım 1–5 done; analyzer + tr.json var; deneme sayfası yalnızca debug; Next: Adım 6), Layout satırına `models/`, `analyzer`, `dictionary_loader` ekle. Commit `git commit -m "Adım 5: neden metinleri ve geliştirme deneme sayfası"`.

# Adım 8 — Barkod + Open Food Facts + çeviri Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** "Barkod okut" → ürün Open Food Facts'ten gelir → Türkçe/İngilizce (ve çevirisi) analiz edilir → Sonuç (K4, K5).

**Architecture:** `OffClient` (http) → `OffProduct` → `ProductEvaluator` (mevcut `Analyzer` + `Translator` arayüzü + alerjen etiketi eşlemesi) → mevcut Sonuç ekranı. Kamera, çeviri ve ağ arayüzlerin arkasında; testler sahtelerini kullanır.

**Tech Stack:** Flutter 3.47 / Dart 3.13; `mobile_scanner`, `http`, `google_mlkit_translation`; `flutter_test`, `package:http/testing.dart`.

**Spec:** `docs/superpowers/specs/2026-12-23-adim8-barkod-design.md` (SPEC 1.5)

## Global Constraints

- Yeni paketler yalnızca `mobile_scanner`, `http`, `google_mlkit_translation` (controller kullanıcının terminalinde ekler). provider yok; StatefulWidget + setState.
- Ekran yazıları yalnızca `lib/app_strings.dart`; tanımlayıcılar İngilizce, yorumlar kısa Türkçe; acemi biri her satırı anlatabilmeli.
- İletişim e-postası kod ve dosyalara YAZILMAZ: `const String.fromEnvironment('OFF_CONTACT')`; User-Agent `Okibi/1.0` ya da `Okibi/1.0 (<değer>)`.
- Yeşil yalnızca Türkçe ya da İngilizce metin doğrulandıysa; emin olunamayan durumda yeşil verilmez.
- Hata, internet yokluğu, zaman aşımı (8 sn), bozuk yanıt ya da çeviri hatası uygulamayı kapatmaz.
- Testler ağ, kamera ve ML Kit çağırmaz.
- Mevcut testler değiştirilmeden geçer (arayüz uyarlamaları hariç).

## Review Focus

1. Barkod olarak rakam olmayan / çok uzun değer okunur → sorgu yapılmaz, "bulunamadı". Test: Task 1.
2. Open Food Facts alanları boş string ya da eksik, `allergens_tags` yok → çökme yok. Test: Task 1.
3. Metinde `_süt_` gibi alt çizgili alerjen işareti → yine bulunur. Test: Task 2.
4. Çeviri hata verir ya da dil paketi inemez → yeşil değil. Test: Task 2.
5. "Ürün aranıyor…" sırasında geri tuşu → istisna yok, Sonuç açılmaz. Test: Task 3.

---

### Task 1: Open Food Facts verisi

**Files:**
- Create: `lib/models/off_product.dart`, `lib/services/off_client.dart`
- Test: `test/off_client_test.dart`

**Interfaces — Produces:**
- `class OffProduct { final String? name; final String? turkishText; final String? englishText; final bool hasOtherLanguageOnly; final List<String> allergenTags; final List<String> traceTags; factory OffProduct.fromJson(Map<String, dynamic> product) }`
  - boş/boşluk metin = null. `turkishText` = `ingredients_text_tr`, yoksa `lang == 'tr'` iken `ingredients_text`. `englishText` = `ingredients_text_en`, yoksa `lang == 'en'` iken `ingredients_text`. `hasOtherLanguageOnly` = ikisi de null ve `ingredients_text` dolu.
- `class OffClient { OffClient({http.Client? client}); static OffClient instance; Future<OffProduct?> fetch(String barcode); static String get userAgent; }`
  - barkod `^\d{8,14}$` değilse istek yapmadan null. URL `https://world.openfoodfacts.org/api/v2/product/{barcode}.json?fields=product_name,lang,ingredients_text,ingredients_text_tr,ingredients_text_en,allergens_tags,traces_tags`, başlık `User-Agent`, `.timeout(8 sn)`. HTTP ≠ 200, `status != 1`, istisna, bozuk JSON → null. Gövde UTF-8 olarak çözülür (`utf8.decode(response.bodyBytes)`).

- [ ] **Step 1: Failing tests** (`MockClient`): başarılı yanıt (Türkçe karakterli metin doğru çözülür; `lang: en` + yalnız `ingredients_text` → `englishText`); `lang: de` → `hasOtherLanguageOnly`; boş stringler → null, etiket yok → boş liste; `status: 0`, HTTP 503, istisna, `'abc'` gövdesi → null; `fetch('abc')` ve `fetch('123')` istemciyi hiç çağırmaz; istekte `User-Agent` = `Okibi/1.0` ve `fields` parametresi.
- [ ] **Step 2:** FAIL. **Step 3:** uygula. **Step 4:** `flutter test`, `flutter analyze` temiz.
- [ ] **Step 5: Commit** `git commit -m "Open Food Facts istemcisi"`.

### Task 2: Ürün değerlendirme ve çeviri arayüzü

**Files:**
- Create: `lib/services/translator.dart` (arayüz), `lib/services/product_evaluator.dart`
- Modify: `lib/app_strings.dart` (etiket bulgusu adı)
- Test: `test/product_evaluator_test.dart` (gerçek `tr.json`, sahte `Translator`)

**Interfaces:**
- Consumes: Task 1 `OffProduct`; `Analyzer.analyze`, `AnalysisResult`, `Finding`, `FindingKind`, `ResultStatus`.
- Produces:
  - `abstract class Translator { Future<bool> isReady(); Future<String> toTurkish(String english); }` (`static Translator instance` Task 3'te gerçek sınıfla).
  - `class ProductEvaluation { final AnalysisResult result; final bool usedTranslation; final bool translationFailed; final bool otherLanguageOnly; }`
  - `class ProductEvaluator { ProductEvaluator(Analyzer analyzer, Translator translator); Future<ProductEvaluation?> evaluate(OffProduct product, Set<String> selectedIds); }`
- Kurallar:
  - `turkishText` → `analyze('İçindekiler: $text', ids)`.
  - `englishText` → aynı şekilde analiz **ve** `toTurkish(text)` sonucu da analiz; çeviri istisna verirse `translationFailed`.
  - Etiket bulguları (yalnız seçili id'ler): `allergens_tags` → `definite`, `traces_tags` → `trace`; `matchedText` = `AppStrings.offTagSource` = `'Open Food Facts alerjen bilgisi'`. Eşleme tasarımdaki tablo.
  - Hiç metin yoksa (tr/en/başka dil) ve iki etiket listesi de boşsa → `null`.
  - Bulgular: tr, en, çeviri, etiket sırasıyla birleşim (tekrarsız); `freeClaims` birleşimi.
  - `unreadable` = en az bir metin analiz edildi ve hepsi okunamadı.
  - Renk: `definite` varsa danger; yoksa bulgu varsa, ya da Türkçe/İngilizce metin yoksa, ya da `translationFailed`, ya da `unreadable` → caution; yoksa safe.
  - `noSensitivitiesSelected` = `selectedIds.isEmpty && !unreadable`.

- [ ] **Step 1: Failing tests:** Türkçe metin buğday unu {gluten} → danger; İngilizce `'sugar, whole milk powder'` {lactose} → danger; İngilizce sözlükte olmayan kelime + sahte çeviri `'şeker, peynir'` {lactose} → danger, `usedTranslation`; temiz İngilizce + temiz çeviri → safe; çeviri hata → caution + `translationFailed`; yalnız başka dil + etiket `en:milk` {lactose} → danger; yalnız başka dil, etiket yok → caution + `otherLanguageOnly`; temiz metin + `traces_tags: en:nuts` {tree_nuts} → caution trace; `en:fish` {vegan} → danger; metinsiz ve etiketsiz → null; `'_süt_ tozu'` {lactose} → danger.
- [ ] **Step 2–4:** FAIL → uygula → `flutter test` PASS, `analyze` temiz.
- [ ] **Step 5: Commit** `git commit -m "Ürün değerlendirme: Türkçe, İngilizce, çeviri ve alerjen etiketleri"`.

### Task 3: Barkod ekranı, gerçek çevirmen, Sonuç ve SPEC 1.5

Ön koşul (controller): `flutter pub add mobile_scanner http google_mlkit_translation` kullanıcının terminalinde (Task 1'den önce yapılır).

**Files:**
- Create: `lib/services/barcode_reader.dart`, `lib/services/mlkit_translator.dart`, `lib/screens/product_lookup_screen.dart`
- Modify: `lib/screens/barcode_screen.dart` (gerçek tarayıcı), `lib/screens/home_tab.dart`, `lib/screens/result_screen.dart`, `lib/app_strings.dart`, `lib/services/translator.dart` (`static instance`), `android/app/src/main/AndroidManifest.xml` (`INTERNET`), `SPEC.md`, `CLAUDE.md`
- Test: `test/barcode_flow_test.dart`; `test/navigation_test.dart` barkod testi sahte okuyucuyla güncellenir

**Interfaces:**
- Consumes: Task 1–2; `reasonLines`, `DictionaryLoader.load()`, `ProfileStore.instance.load`, `AuthService.instance.currentUser`.
- Produces:
  - `abstract class BarcodeReader { static BarcodeReader instance; Future<String?> scan(BuildContext context); }` — gerçek sınıf `BarcodeScreen`'i açar (`push<String>`).
  - `BarcodeScreen`: `MobileScanner(onDetect:, errorBuilder:)` **controller verilmeden** (yaşam döngüsünü paket yönetir); ilk 8–14 haneli `rawValue` ile bir kez `pop(value)`; mor çerçeve, `AppStrings.barcodeHint`; izin reddi → `cameraPermissionNeeded`, diğer hata → `unexpectedError`. "Örnek barkodu oku" kalkar.
  - `MlKitTranslator implements Translator` — `OnDeviceTranslatorModelManager` ile `tr` modeli yoksa indirir (`isWifiRequired: false`; imza paket kaynağından doğrulanır), `OnDeviceTranslator(english → turkish)`, `finally` close; indirme başarısızsa istisna.
  - `ProductLookupScreen(barcode)`: "Ürün aranıyor…", İngilizce metin var ve `!isReady()` ise "Çeviri dil paketi indiriliyor (yaklaşık 30 MB)…"; bulunursa `pushReplacement(ResultScreen)`; `null` → `pop(LookupEnd.notFound)`; hata → `pop(LookupEnd.error)`. Her await sonrası `mounted` kontrolü.
  - Ana sayfa: notFound → `AlertDialog` `'Ürün bulunamadı, etiketi fotoğraflayın'` — "Kapat" / "Etiketi çek" (etiket akışını başlatır); error → `unexpectedError` SnackBar; iptal → hiçbir şey; `_busy` her yolda sıfırlanır.
  - `ResultScreen` ek isteğe bağlı alanlar: `String? productName`, `List<String> footnotes`. Barkod sonucunda footnotes: `'Kaynak: Open Food Facts'`, `'Bu bilgileri gönüllüler girer.'`, çeviri kullanıldıysa `'İngilizce metin Google çevirisiyle de kontrol edildi (powered by Google Translate).'`. `translationFailed` → neden satırlarının başına `'Çeviri yapılamadı; İngilizce metin tam doğrulanamadı.'`; `otherLanguageOnly` → `'Türkçe ya da İngilizce içindekiler yok; etiketi fotoğraflayın.'`.

- [ ] **Step 1: Failing tests** (sahte `BarcodeReader`, `OffClient(client: MockClient)`, sahte `Translator`): Barkod okut → Sonuç'ta ürün adı, kırmızı, neden, "Kaynak: Open Food Facts"; `status: 0` ve istisna → "Ürün bulunamadı, etiketi fotoğraflayın" penceresi, "Kapat" → Ana sayfa, düğme açık (K5); okuyucu null → hiçbir şey; arama sürerken geri → istisna yok, Sonuç yok; çeviri hatası → sarı + uyarı satırı.
- [ ] **Step 2–4:** FAIL → uygula → `flutter test` PASS, `analyze` temiz. Gradle/`flutter run` yok.
- [ ] **Step 5:** SPEC 1.5 (§2.3, §3 Barkod satırı, §6, §8 çeviri de eğitilmiş model notu, paket listesi, değişiklik günlüğü); CLAUDE.md "Current state". Commit `git commit -m "Barkod okutma ve çeviri (Adım 8, SPEC 1.5)"`.

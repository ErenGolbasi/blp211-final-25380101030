# Adım 6 (+7) — Etiket tarama ve gerçek Sonuç ekranı Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** "Etiket tara" → telefon kamerası → ML Kit OCR → kural motoru → gerçek Sonuç ekranı (K3).

**Architecture:** Sonuç ekranı gerçek `AnalysisResult` + hazır neden satırları alır; satırları tek bir yardımcı kurar (deneme sayfası da onu kullanır). Kamera ve OCR `LabelReader` arayüzünün arkasındadır (`static instance`, testte sahtesi). Ana sayfa fotoğrafı alır, `LabelScanScreen` yükleniyor göstergesiyle okur + analiz eder, Sonuç'a geçer.

**Tech Stack:** Flutter 3.47 / Dart 3.13; `image_picker`, `google_mlkit_text_recognition` (Latin, Android'de varsayılan paketli model); `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-21-adim6-etiket-tarama-design.md`

## Global Constraints

- Paketler yalnızca `image_picker` ve `google_mlkit_text_recognition` (SPEC §6); provider yok; StatefulWidget + setState.
- Ekran yazıları yalnızca `lib/app_strings.dart`'ta; tanımlayıcılar İngilizce, yorumlar kısa Türkçe; acemi biri her satırı anlatabilmeli.
- Okunan metin ekranda gösterilmez/düzeltilmez (SPEC §2.3). Fotoğraf okunduktan sonra silinir.
- Hiçbir hata, iptal ya da boş metin uygulamayı kapatmaz; hata → `AppStrings.unexpectedError`.
- Geçmiş kaydı, barkod, galeri, sesli okuma bu adımda yok.
- Testler gerçek kamera/ML Kit çağırmaz (sahte `LabelReader`); gerçek akış telefonda K3 ile denenir.

## Review Focus

1. Kullanıcı kamerada vazgeçer → hiçbir ekran açılmaz, Ana sayfada kalınır. Test: Task 2.
2. OCR boş metin döner → sarı + `unreadableText`. Test: Task 2.
3. OCR/kamera istisna fırlatır → Ana sayfada `unexpectedError` bildirimi, düğme yeniden kullanılabilir. Test: Task 2.
4. Okuma sürerken geri tuşu / ekran kapanır → `mounted` kontrolleri, istisna yok. Test: Task 2 (okuma bitmeden pop).
5. Hiç hassasiyet seçilmemiş → yeşil + `noSensitivitiesSelected`. Test: Task 1.

---

### Task 1: Gerçek Sonuç ekranı ve neden satırları

**Files:**
- Create: `lib/services/result_text.dart`
- Modify: `lib/screens/result_screen.dart`, `lib/screens/barcode_screen.dart`, `lib/screens/history_tab.dart`, `lib/screens/home_tab.dart` (Etiket tara şimdilik örnek sonuca gider; Task 2 değiştirir), `lib/screens/dev_analyze_screen.dart` (kendi satır kurma kodu yerine yardımcıyı kullanır), `lib/app_strings.dart`
- Test: `test/result_screen_test.dart`; mevcut `test/navigation_test.dart` ve `test/dev_analyze_test.dart` geçmeye devam eder

**Interfaces:**
- Consumes: `AnalysisResult`, `Finding`, `FindingKind`, `ResultStatus`, `Dictionary` (`sensitivities[].id/.description`), `AppStrings.describeFinding(Finding, String description)`, `unreadableText`, `noSensitivitiesSelected`, `resultSafe/Caution/Danger`, `ResultCard(status, title, detail)`.
- Produces:
  - `List<String> reasonLines(AnalysisResult result, Dictionary dictionary)` — sıra: `unreadable` ise önce `unreadableText`; sonra her bulgu için `describeFinding`; bulgu yok ve `noSensitivitiesSelected` ise `[noSensitivitiesSelected]`.
  - `String statusTitle(ResultStatus status)` → resultSafe / resultCaution / resultDanger.
  - `class ResultScreen extends StatelessWidget { const ResultScreen({super.key, required this.result, required this.reasons, this.isSample = false}); final AnalysisResult result; final List<String> reasons; final bool isSample; }` — ListView: `isSample` ise `AppStrings.sample` etiketi; `ResultCard(status: result.status, title: statusTitle(...), detail: reasons.join('\n'))` (reasons boşsa `AppStrings.noRiskFound`); altta `AppStrings.checkPackage`.
  - `AppStrings.noRiskFound = 'Seçtiğiniz hassasiyetlerle eşleşen madde bulunamadı.'`
  - Örnek veri: `const AnalysisResult sampleResult` (danger, `[Finding('gluten', definite, 'buğday unu')]`, unreadable false, noSensitivitiesSelected false) ve `const List<String> sampleReasons = [AppStrings.sampleResultDetail]` — `result_screen.dart`'ta; Barkod ve Geçmiş `ResultScreen(result: sampleResult, reasons: sampleReasons, isSample: true)` açar. Kullanılmayan `sampleResultTitle` silinir.

- [ ] **Step 1: Failing tests** `test/result_screen_test.dart` (gerçek `tr.json` dosyadan):
  - `reasonLines`: danger bulgusu → `['Buğday unu: gluten içerir.']`; unreadable + bulgu yok → `[AppStrings.unreadableText]`; bulgu yok + noSensitivitiesSelected → `[AppStrings.noSensitivitiesSelected]`; safe + bulgu yok → `[]`.
  - `statusTitle` üç değer.
  - Widget: `ResultScreen(result: <danger>, reasons: ['Buğday unu: gluten içerir.'])` → `find.text(AppStrings.resultDanger)`, `find.text('Buğday unu: gluten içerir.')`, `find.text(AppStrings.checkPackage)` bulunur, `find.text(AppStrings.sample)` bulunmaz; `isSample: true` → `AppStrings.sample` bulunur; safe + `reasons: []` → `AppStrings.noRiskFound`.
- [ ] **Step 2:** `flutter test test/result_screen_test.dart` → FAIL.
- [ ] **Step 3:** Uygula; çağıranları güncelle; deneme sayfası `reasonLines` + `statusTitle` kullanır.
- [ ] **Step 4:** `flutter test` tümü PASS, `flutter analyze` temiz.
- [ ] **Step 5: Commit** `git commit -m "Gerçek sonuç ekranı ve neden satırları"`.

### Task 2: Kamera + OCR akışı

Ön koşul (controller yapar, kullanıcının terminalinde): `flutter pub add image_picker google_mlkit_text_recognition`.

**Files:**
- Create: `lib/services/label_reader.dart` (arayüz + `MlKitLabelReader`)
- Create: `lib/screens/label_scan_screen.dart`
- Modify: `lib/screens/home_tab.dart` (StatefulWidget olur), `lib/app_strings.dart`, `ios/Runner/Info.plist`
- Test: `test/label_scan_test.dart`; `test/navigation_test.dart`'taki "Etiket tara Sonuç açar" testi sahte okuyucuyla güncellenir

**Interfaces:**
- Consumes: Task 1'in `ResultScreen`, `reasonLines`; `DictionaryLoader.load()`, `Analyzer`, `ProfileStore.instance.load`, `AuthService.instance.currentUser`.
- Produces:
  - `abstract class LabelReader { static LabelReader instance = MlKitLabelReader(); Future<String?> takePhoto(); Future<String> readText(String photoPath); }` — `takePhoto` vazgeçilirse `null`; `readText` metni döndürür ve fotoğraf dosyasını siler (hata olsa da, `finally`).
  - `MlKitLabelReader`: `ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 2000, imageQuality: 90)`; `TextRecognizer(script: TextRecognitionScript.latin)` + `InputImage.fromFilePath` + `processImage` → `.text`; `finally { recognizer.close(); File(path).delete() (varsa) }`.
  - `class LabelScanScreen extends StatefulWidget { const LabelScanScreen({super.key, required this.photoPath}); }` — tam ekran `CircularProgressIndicator` + `AppStrings.readingLabel`; initState'te: readText → seçimleri yükle → analiz → `pushReplacement(ResultScreen(result, reasons))`. Hata → `Navigator.pop(context, false)`. Her await sonrası `if (!mounted) return;`.
  - Ana sayfa: Etiket tara → `_busy` true, `takePhoto()`; null → bir şey yapma; yol gelirse `push<bool>(LabelScanScreen)`; dönen değer `false` ise veya `takePhoto` istisna fırlatırsa `SnackBar(AppStrings.unexpectedError)`; sonunda `_busy` false. `_busy` iken düğme kapalı.
  - `AppStrings.readingLabel = 'Etiket okunuyor…'`.
  - Info.plist: `NSCameraUsageDescription` = "Okibi, içindekiler etiketinin fotoğrafını çekmek için kamerayı kullanır."; `NSPhotoLibraryUsageDescription` = "Okibi, fotoğraf seçmek için galeriye erişebilir." (image_picker App Store gereği).

- [ ] **Step 1: Failing tests** `test/label_scan_test.dart` — `FakeLabelReader({String? path = 'x.jpg', String text = '', Object? error, Completer<String>? gate})`; setUp: InMemory depolar, kullanıcı kayıt+giriş, `ProfileStore.instance.save(id, {'gluten'})`, `LabelReader.instance = fake`. Kabuk açılır, "Etiket tara"ya dokunulur (asset yükleme için gerekirse `tester.runAsync`):
  - `'İçindekiler: buğday unu, şeker, tuz.'` → Sonuç: `AppStrings.resultDanger` ve `'Buğday unu: gluten içerir.'` görünür (K3'ün uygulama kısmı).
  - `path: null` (vazgeçti) → `LabelScanScreen` ve `ResultScreen` yok, `AppStrings.scanLabel` görünür, SnackBar yok.
  - `text: ''` → `AppStrings.resultCaution` ve `AppStrings.unreadableText`.
  - `readText` hata → Ana sayfa + `AppStrings.unexpectedError`; düğmenin `onPressed`'i null değil.
  - `takePhoto` hata → aynı.
  - Okuma sürerken (`gate` tamamlanmamış) `pageBack` → sonra `gate.complete(...)` → istisna yok, `ResultScreen` yok.
- [ ] **Step 2:** testler FAIL.
- [ ] **Step 3:** Uygula. `navigation_test`'te "Etiket tara Sonuç açar" sahte okuyucuyla gerçek sonucu bekler.
- [ ] **Step 4:** `flutter test` tümü PASS, `flutter analyze` temiz. Gradle/`flutter run` çalıştırma (sandbox'ta çalışmaz); Android derlemesini kullanıcı F5 ile dener.
- [ ] **Step 5:** CLAUDE.md "Current state"i güncelle (Adım 1–7 bitti sayılır: etiket tarama + gerçek Sonuç; Next: Adım 8 barkod). Commit `git commit -m "Adım 6: kamera ve OCR ile etiket tarama"`.

# Adım 6b — "İçindekiler" kuralı ve uygulama içi kamera Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Etiket fotoğrafında "İçindekiler" yoksa analiz etmemek, varsa yalnızca o bölümü analiz etmek; telefonun kamerası yerine uyarılı uygulama içi kamera.

**Architecture:** Saf `ingredientsSection(text)` fonksiyonu başlığı bulur. `LabelReader.takePhoto(context)` artık Okibi'nin `LabelCameraScreen`'ini açar (`camera` paketi). `LabelScanScreen` OCR sonrası bölümü bulamazsa `ScanEnd.noIngredients` ile kapanır; Ana sayfa "Tekrar çek / Kapat" penceresi gösterir.

**Tech Stack:** Flutter 3.47 / Dart 3.13; `camera`, `google_mlkit_text_recognition`; `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-21-adim6b-icindekiler-kamera-design.md` (SPEC 1.2)

## Global Constraints

- Paketler: `camera` eklenir, `image_picker` kaldırılır (controller kullanıcının terminalinde yapar). Başka paket yok; provider yok.
- Ekran yazıları yalnızca `lib/app_strings.dart`; tanımlayıcılar İngilizce, kısa Türkçe yorumlar; acemi biri her satırı anlatabilmeli.
- Testler gerçek kamera/ML Kit çağırmaz; kamera ekranının kendisi telefonda denenir.
- Hiçbir hata/izin reddi/iptal uygulamayı kapatmaz. Fotoğraf okunduktan sonra silinir. Okunan metin gösterilmez.
- KVKK: kullanılmayan izin istenmez (mikrofon yok), veri cihazdan çıkmaz.

## Review Focus

1. OCR "İçindekiler"i bozuk okur ("lçindekiler", "ICINDEKILER", "1çindekiler") → yine bulunur. Test: Task 1.
2. "İçindekiler" kelimesi başka bir kelimenin içinde ("içindekilerden" değil; "dışındakiler" gibi) → yanlış bulunmaz. Test: Task 1.
3. Kamera ekranı açıkken uygulama arka plana gider ve döner → kamera yeniden açılır, çökme yok (telefonda).
4. "Tekrar çek" art arda birkaç kez → her seferinde kamera açılır, Ana sayfa düğmesi takılı kalmaz. Test: Task 2.
5. Kamera izni reddedilir → "Kamera izni gerekli", geri dönülür (telefonda; kod yolu okunarak incelenir).

---

### Task 1: `ingredientsSection`

**Files:**
- Modify: `lib/services/analyzer.dart` (top-level fonksiyon; mevcut `turkishLower`/`foldTurkish` kullanılır)
- Test: `test/analyzer_test.dart` (yeni grup)

**Interfaces:**
- Produces: `String? ingredientsSection(String text)` — başlık bulunursa başlığın ilk karakterinden metnin sonuna kadar **orijinal** metni döndürür; bulunamazsa `null`. Başlık: harfsizleştirilmiş küçük metinde, bir kelimenin başında `[il1|!]cindekil` deseni (kelimeden önce harf/rakam olmamalı). Orijinal metin ile katlanmış metnin uzunluğu farklıysa (beklenmez) katlanmış metindeki konum yerine güvenli bir yol seçilir ve yorumla açıklanır.

- [ ] **Step 1: Failing tests**:
  - `'Marka X\nİçindekiler: buğday unu, şeker'` → `'İçindekiler: buğday unu, şeker'`.
  - `'ICINDEKILER: SUT TOZU'`, `'lçindekiler: süt'`, `'1çindekiler: süt'`, `'içindekiler süt'` → hepsi başlıktan başlayan metin (null değil).
  - `'Dışındakiler hariç'`, `'Barkod 8690504158912 Üretim yeri Ankara'`, `''` → `null`.
  - Analiz zinciri: `analyze(ingredientsSection('Sütlü Lezzet\nİçindekiler: şeker, kakao')!, {'lactose'})` → safe (marka adındaki "Sütlü" sayılmaz).
- [ ] **Step 2:** FAIL. **Step 3:** uygula. **Step 4:** `flutter test`, `flutter analyze` temiz.
- [ ] **Step 5: Commit** `git commit -m "İçindekiler bölümünü bulan fonksiyon"`.

### Task 2: Uygulama içi kamera ve "bulunamadı" akışı

Ön koşul (controller): `flutter pub add camera` ve `flutter pub remove image_picker` kullanıcının terminalinde.

**Files:**
- Create: `lib/screens/label_camera_screen.dart`
- Modify: `lib/services/label_reader.dart`, `lib/screens/label_scan_screen.dart`, `lib/screens/home_tab.dart`, `lib/app_strings.dart`, `android/app/src/main/AndroidManifest.xml` (CAMERA izni), `ios/Runner/Info.plist` (`NSPhotoLibraryUsageDescription` kaldırılır; `NSCameraUsageDescription` kalır), `CLAUDE.md`
- Test: `test/label_scan_test.dart`, `test/navigation_test.dart`

**Interfaces:**
- Consumes: Task 1 `ingredientsSection`; mevcut `ResultScreen`, `reasonLines`, `DictionaryLoader`, `Analyzer`, `ProfileStore`.
- Produces:
  - `abstract class LabelReader { static LabelReader instance = MlKitLabelReader(); Future<String?> takePhoto(BuildContext context); Future<String> readText(String photoPath); }` — `MlKitLabelReader.takePhoto` = `Navigator.push<String>(LabelCameraScreen)`; `readText` değişmez (ML Kit + `finally` kapat/sil).
  - `enum ScanEnd { error, noIngredients }` (`label_scan_screen.dart`). `LabelScanScreen`: OCR → `ingredientsSection` null ise `pop(ScanEnd.noIngredients)`; değilse bölümü analiz edip `pushReplacement(ResultScreen)`; hata → `pop(ScanEnd.error)`.
  - `class LabelCameraScreen extends StatefulWidget` — `availableCameras()` içinden arka kamera (yoksa ilk), `CameraController(desc, ResolutionPreset.high, enableAudio: false)`, `WidgetsBindingObserver` ile inactive'de dispose / resumed'da yeniden başlat; `Stack`: `CameraPreview`, mor (`AppColors.purple`) köşeli çerçeve, `AppStrings.cameraHint`, deklanşör (`IconButton`/`FloatingActionButton`, çekerken kapalı), sol üstte geri. `takePicture()` → `Navigator.pop(context, file.path)`. `CameraException` kodu `CameraAccessDenied` / `cameraPermission` ise ekranda `AppStrings.cameraPermissionNeeded` + geri düğmesi; kamera yoksa ya da başka bir başlatma/çekim hatasında ekranda `AppStrings.unexpectedError` + geri düğmesi (pop yok, kullanıcı geri döner → Ana sayfada hiçbir şey olmaz).
  - Ana sayfa: `takePhoto(context)` → null ise hiçbir şey; yol → `push<ScanEnd>(LabelScanScreen)`; `ScanEnd.error` ya da istisna → SnackBar `unexpectedError`; `ScanEnd.noIngredients` → `AlertDialog(title: AppStrings.noIngredientsTitle, content: AppStrings.noIngredientsBody, actions: [Kapat, Tekrar çek])`; "Tekrar çek" seçilirse `_scanLabel()` yeniden çağrılır (`_busy` doğru sıfırlanır).
  - `AppStrings`: `cameraHint = 'Yalnızca "İçindekiler" yazan bölümü çerçeveye alın'`, `cameraPermissionNeeded = 'Kamera izni gerekli. Ayarlardan Okibi\'ye kamera izni verin.'`, `noIngredientsTitle = 'İçindekiler bölümü bulunamadı'`, `noIngredientsBody = 'Lütfen yalnızca "İçindekiler" yazan bölümü çekin.'`, `retake = 'Tekrar çek'`, `close = 'Kapat'`, `takePhoto = 'Fotoğraf çek'` (deklanşör için erişilebilirlik etiketi).
  - AndroidManifest: `<uses-permission android:name="android.permission.CAMERA"/>` ve `<uses-feature android:name="android.hardware.camera" android:required="false"/>`.

- [ ] **Step 1: Failing tests** (`FakeLabelReader.takePhoto(context)` sayaçlı, sırayla yol döndürebilir):
  - `'İçindekiler: buğday unu, şeker, tuz.'` → Sonuç kırmızı + `'Buğday unu: gluten içerir.'` (mevcut, imza güncellenir).
  - `'Marka X kurabiye 250 g'` (başlık yok) → `AppStrings.noIngredientsTitle` ve `noIngredientsBody` görünür, `ResultScreen` yok; "Kapat" → pencere kapanır, Ana sayfa, düğme açık.
  - Aynı, "Tekrar çek" → `takePhoto` ikinci kez çağrılır (sayaç 2); ikinci metin `'İçindekiler: buğday unu, şeker'` → Sonuç kırmızı.
  - `text: ''` → artık "bulunamadı" penceresi (eski unreadable testi güncellenir); `'İçindekiler:'` tek başına → Sonuç sarı + `AppStrings.unreadableText`.
  - Vazgeç (null), `readText` hatası, `takePhoto` hatası, okurken geri → mevcut davranış korunur (testler yeni imzaya uyarlanır).
- [ ] **Step 2:** FAIL. **Step 3:** uygula; `LabelCameraScreen` testlerde açılmaz (gerçek kamera), kod yolları okunarak gözden geçirilir.
- [ ] **Step 4:** `flutter test` tümü PASS, `flutter analyze` temiz. Gradle/`flutter run` yok.
- [ ] **Step 5:** CLAUDE.md "Current state" (uygulama içi kamera + İçindekiler kuralı; SPEC 1.2) güncellenir. Commit `git commit -m "Uygulama içi etiket kamerası ve İçindekiler kuralı"`.

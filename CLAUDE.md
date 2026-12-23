# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Okibi is a BLP211 (Mobil Programlama) final project: a Flutter app that checks packaged-food ingredient lists against the user's allergy/diet sensitivities and shows green / yellow / red with reasons. **`SPEC.md` is the contract** — features not written there must not be added; if something has to change, update SPEC.md (and its change log, section 9) first. `docs/PLAN.md` is the step-by-step build plan (Adım 0–12) and the target architecture.

Current state: Adım 1–10 done (Adım 10: Firebase accounts, SPEC 1.12–1.13, passed on the phone; verification mails go through the user's Gmail via the console's SMTP settings and may still land in spam, so `VerifyEmailScreen` shows a spam notice) (Adım 9: each label/barcode result is saved as a `ScanRecord` snapshot via `HistoryStore`; the Geçmiş tab lists, reopens, swipe-deletes and clears them, SPEC 1.8; K6 passed on the phone; SPEC 1.10: a result without a product name asks for one (`ProductNameDialog`, `ResultScreen.unnamedRecordId`, `HistoryStore.rename`), and delete/clear move records to `deleted_scans` instead of erasing them — user's choice; `lib/privacy_notice.dart` says so) (Adım 8: `BarcodeReader`/`BarcodeScreen` (`mobile_scanner`) → `ProductLookupScreen` → `OffClient` → `ProductEvaluator` (Turkish + English text + on-device ML Kit translation `Translator`/`MlKitTranslator` + Open Food Facts allergen tags) → Result; SPEC 1.5; phone test of K4/K5 pending) (label scan: in-app camera screen `LabelCameraScreen` (`camera` package; `image_picker` came back in 1.17 for the gallery only) + on-device OCR via `LabelReader` → only the text from the "İçindekiler" heading onward is analyzed (`ingredientsSection`; no heading → "bulunamadı" dialog with Kapat / Tekrar çek, SPEC 1.2) → real Result screen; rule engine `lib/services/analyzer.dart` + `assets/dictionary/tr.json` exist and are tested; SPEC 1.7: the label camera takes 3 frames per press (`LabelPhoto`, `LabelReader.readTexts`), a "Yuvarlak paket" mode also reads a cylinder-unwrapped frame (`cylinder_unwrap.dart`), `analyzeReadings` merges readings (headless frames count as yellow; no common ingredient word → never green), heading/allergen words tolerate OCR errors (`analyze(..., fuzzy: true)` → yellow `FindingKind.unclear`); SPEC 1.3: "… içermez" statements are read by walking back from the negation over known words only (when unsure, not negated) and listed on the Result screen via `AnalysisResult.freeClaims` / `FreeClaimsList`; the barcode path (Adım 8) has no "İçindekiler" heading, so prefix its ingredient text with "İçindekiler: " before `analyze`; `DevAnalyzeScreen` paste-and-analyze page is shown only in debug via `kDebugMode`). The app has 9 screens with a bottom `NavigationBar` (Ana sayfa, Geçmiş, İstatistik, Profil; Barkod and Sonuç open full-screen over the tabs), accounts in Firebase (SPEC 1.12, see Architecture): `AuthGate`/`auth_flow.dart` shows Login, VerifyEmail, AccountSetup (username + consent) or the shell according to `AuthService.step()`. Profile selections are saved per account via `ProfileStore` (stable English ids such as `gluten`, `lactose`; `AppStrings.sensitivities` maps id → Turkish name).  Theme lives in `lib/app_theme.dart` (`AppTheme.night()`, "Mor Gece", SPEC 1.11): dark purple background, translucent "glass" boxes, lilac accent; result colors use `AppColors.safe/caution/danger` (+ `…Bg`). Scaffolds are transparent, so every full screen (except the camera screens) is wrapped in `NightBackground` (moving soft lights, no blur filter). Looping animations check `canLoop` (`lib/widgets/motion.dart`); `test/flutter_test_config.dart` turns them off, otherwise `pumpAndSettle` never ends. Use these instead of hard-coded colors. SPEC 1.14: the Geçmiş tab has search and filter chips (`history_filter.dart`), long-press rename and "Güvenli ürünlerim" (`ScanRecord.favorite`; "Tümünü sil" keeps favourites). Each record stores the sensitivities it was checked for (`checkedFor`, null in older records) and its barcode; `staleReason` (`record_check.dart`) decides when an old green result must be shown with a "Yeniden tarayın" warning, so always pass `stale` when opening `ResultScreen.record`. SPEC 1.15: 28 sensitivities in 4 groups (`AppStrings.sensitivityGroups`; `sensitivities` is the flat list, same order as `tr.json`). Old combined ids (`lactose`, `fish_shellfish`, `mustard_celery`) are split by `expandLegacyIds` when read. `milk` = allergy, `lactose_intolerance` ignores "laktozsuz süt" and turns yellow when the whole product is lactose-free (`freeWords`/`freeSignals`/`coreWords` in `tr.json`). The user's own banned items (`own_items.dart`) are ids like `own:tarçın` inside the same selection set; `Analyzer.analyze` adds their rules itself (user confirmed on the `Pixel_6a` emulator, 23.12.2026). SPEC 1.16: the İstatistik tab (`stats_tab.dart`) and the three-column box on Ana sayfa (`StatusColumns`) show counts from `computeStats` (`scan_stats.dart`, pure Dart, nothing stored); records keep `foundFor` (ids that warned, null in older records), so every new `ScanRecord` must pass `foundFor: result.foundIds` (user confirmed on the emulator, 23.12.2026). SPEC 1.17: "Galeri" on the label camera screen → `PhotoPicker` (`image_picker`; returns a cache copy, so deleting it never touches the original) → `LabelCropScreen` (`photo_crop.dart`, own code with `dart:ui`, no cropping package) → the same `LabelPhoto` path as the camera; the camera is off while `_picking` (user confirmed on the emulator, 23.12.2026). Next are the chosen extras (read-aloud, share, onboarding), then Adım 11 (real-product testing) and Adım 12 (release, KVKK).

Layout: `lib/screens/` (one file per screen; `main_shell.dart` holds the tabs), `lib/models/` (analysis, dictionary, result_status, scan_record, sensitivity), `lib/services/` (history_store, firestore_history_store, scan_stats, reading_merger, label_reader, analyzer, dictionary_loader, auth_rules, auth_backend + firebase_auth_backend, account_store + firestore_account_store (also the real `ProfileStore`), auth_service, own_items, photo_picker, photo_crop), `lib/widgets/` (result_card, notice_dialog, product_name_dialog, free_claims, night_background, scan_button, motion, record_style, stat_bars, haptics), `lib/app_strings.dart`. Tests never touch Firebase: they set `AuthService.instance = newAuthService()`, the InMemory `ProfileStore`/`HistoryStore`, and call `signIn('test1')` (`test/helpers.dart`).

## Commands

Run from the repo root. Flutter 3.47 / Dart 3.13, SDK at `C:\flutter`.

```powershell
flutter pub get
flutter analyze                                   # lints: flutter_lints
flutter test                                      # all tests
flutter test test/analyzer_test.dart              # one file
flutter test --plain-name "buğday unu"            # one test by name
flutter test --no-pub …                           # if the package check hangs on the network
flutter devices
flutter run -d <device-id>
flutter build apk --release                       # Adım 12; signing keys are gitignored
```

Devices: Android emulator `Pixel_6a` (start it in the user's terminal with `emulator.exe -avd Pixel_6a -camera-back webcam0 -no-snapshot` (loading the saved snapshot hung once) so labels can be shown to the PC's USB camera; Google sign-in needs a Google account added on the emulator), and the user's phone (TECNO POVA Neo 2, Android 12, arm64) over USB or wireless ADB. Wireless reconnect helper: `C:\projeler\telefon-bagla.cmd` (port changes after reboot/toggle; mDNS discovery doesn't work on this network, so it asks for ip:port). No Mac/iPhone: iOS code and Info.plist permission strings are written but never built or tested.

## Environment gotchas (this machine)

- Run `flutter run`, `pub get`, Gradle and anything network-heavy in the user's own terminal, not the agent sandbox: sandboxed Gradle fails with "Unable to establish loopback connection" and sandbox network is flaky. Never launch VS Code from the sandbox for the same reason.
- A black screen on the phone in debug mode usually means the app is paused waiting for the slow wireless ADB link to attach — not an Impeller problem (tested both ways). Wait, or use the cable.
- VS Code workspace settings pin `dart.flutterSdkPath` to `C:\flutter` (the user-level setting points at a stale path) and disable format-on-save for YAML (Prettier was rewriting `pubspec.yaml`).

## Architecture (target, per SPEC §5–6 and docs/PLAN.md §4)

Two input paths feed **one** rule engine:

```
camera → ML Kit OCR (on-device) ─┐
                                  ├→ text normalize → analyzer (dictionary + rules) → result → Firestore history
barcode → Open Food Facts API  ──┘                         ↑ user's selected sensitivities
```

- `lib/services/analyzer.dart` is the core and must be deterministic (same text → same result) and covered by `flutter test`. Color rule: red = definite keyword/E-code match for a selected sensitivity; yellow = "içerebilir / eser miktarda" sentences, suspicious items (e.g. E471 for vegan), or text too short/unreadable; green = no match. Negations like "glutensiz", "laktozsuz", "… içermez" must not turn red. Normalize Turkish casing (İ→i, I→ı) and also match an ASCII-folded copy to tolerate OCR errors.
- Dictionary ships as `assets/dictionary/tr.json` (28 sensitivities listed in SPEC §5); keep it extensible to more sensitivities and other languages (`en.json` later).
- All UI strings live in `lib/app_strings.dart` (future localization), not inline in widgets.
- Accounts and data (SPEC 1.12): Firebase Auth (e-mail + password with verification, Google; no SMS, no phone number) and Cloud Firestore `users/{uid}` (username, consent, sensitivities), `users/{uid}/scans`, `users/{uid}/deleted_scans` (never shown). `firestore.rules` limits each user to their own section. Rules that matter: `ProfileStore.load` must throw, never return an empty set, when the document cannot be read (empty = false green); Firestore writes are not awaited because they only finish when the server answers (offline scans would hang); nothing is written before consent. Never put an e-mail address in the repo: the Google support e-mail lives in the gitignored `firebase.auth.json`, the notice's contact comes from `--dart-define=PRIVACY_CONTACT=…`. In PowerShell use `firebase.cmd` (the .ps1 is blocked). Rules test: `firebase.cmd emulators:exec --only firestore --project demo-okibi "node tool/rules_test.mjs"`.
- English "does not contain / … free" claims and allergen names on Turkish labels are handled by the `english*` fields in `tr.json` (exact-word matching, forward walk).
- Open Food Facts (besides Firebase and the translation model download) is the only network use: `https://world.openfoodfacts.org/api/v2/product/{barcode}.json`, with User-Agent `Okibi/1.0`; a contact is added only via `--dart-define=OFF_CONTACT=…` — never write an e-mail address into the repo. Show "Kaynak: Open Food Facts" on the result. Not found → "Ürün bulunamadı, etiketi fotoğraflayın"; offline / timeout → `OffOfflineException` → `NoticeDialog` "İnternet erişimi yok" (which still shows that sentence), never crash (SPEC K5).
- State management: plain `StatefulWidget` + `setState` and simple service classes. **No `provider`/riverpod** — not in SPEC's package list.
- Allowed extra packages (SPEC §6): `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `camera` (in-app label camera), `image_picker` (gallery only), `google_mlkit_text_recognition`, `mobile_scanner`, `http`, `google_mlkit_translation`; `flutter_tts` only for the optional step. Adding any other package requires a SPEC update.

## Conventions

- Identifiers (variables, classes, files) in **English**; UI text and all communication with the user in **Turkish**.
- Acceptance criteria K1–K13 in SPEC §7 are the definition of done for each feature.

## Working with this user

- Beginner in Flutter/Dart: Claude writes the code and explains each step in plain Turkish; the user runs it from VS Code (F5, Ctrl+S = hot reload, Ctrl+Shift+F5 = hot restart) and confirms they understand it. The course allows AI tools but the student must be able to explain every line in the demo.
- When the user says "devam" / "devam edelim", first brainstorm the next step with them and ask about open decisions before building.
- Commit at the end of each plan step with a Turkish message; repo is private at `github.com/ErenGolbasi/okibi` (`gh` is installed and logged in).

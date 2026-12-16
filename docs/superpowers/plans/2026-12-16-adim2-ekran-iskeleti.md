# Adım 2+3: Ekran iskeleti, gezinme, veritabanı ve hesap — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Okibi Giriş ekranıyla açılır; gerçek hesap oluşturma/giriş (telefonda sqflite) çalışır; giriş sonrası alt sekme çubuklu kabukta Ana sayfa / Geçmiş / Profil ve oradan Barkod ve Sonuç sayfalarına gidilir.

**Architecture:** Saf Dart kurallar (`auth_rules.dart`) → `UserStore` arayüzü (sqflite uygulaması + testler için bellek içi uygulama) → `AuthService` (kayıt/giriş/oturum) → ekranlar. Gezinme Flutter `Navigator` + `NavigationBar` + `IndexedStack`. Tüm yazılar `AppStrings`, tüm renkler `AppColors`/tema.

**Tech Stack:** Flutter 3.47 / Dart 3.13, `sqflite` ^2.4.7, `path` ^1.9.1, `crypto` ^3.0.8, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-16-adim2-ekran-iskeleti-design.md` (ve `SPEC.md`)

## Global Constraints

- Yalnızca SPEC 6'da izinli paketler; bu planda eklenenler: `sqflite`, `path`, `crypto`. `provider` vb. yok.
- Kod tanımlayıcıları İngilizce; ekrandaki her yazı Türkçe ve `lib/app_strings.dart` içinde.
- Renkler yalnızca `AppColors` / `AppTheme` (lib/app_theme.dart); sabit renk kodu yazılmaz.
- Şifre asla düz saklanmaz: 16 bayt rastgele tuz, `sha256(tuz + şifre)` hex.
- Kullanıcı adı: baş/son boşluk silinir, Türkçe kurala göre küçük harfe çevrilir (İ→i, I→ı); en az 3 karakter. Şifre en az 6 karakter.
- Hata metni (SPEC senaryo 2) birebir: `Kullanıcı adı veya şifre hatalı`.
- Çıkış düğmesi üst şeridin **solunda** (`AppBar.leading`).
- Otomatik giriş yok; uygulama her açılışta Giriş ekranıyla başlar.
- `flutter pub add`, `flutter run` ve derleme kullanıcının terminalinde / VS Code'da çalıştırılır (ajan sanal ortamında Gradle çalışmaz). `flutter analyze` ve `flutter test` ajan ortamında çalışır.
- Kullanıcı Flutter'a yeni: her yeni dosyanın başında 1–3 satır Türkçe açıklama yorumu.

## Review Focus

1. Türkçe büyük harfli kullanıcı adı ("İREM", "IŞIK") kayıtta ve girişte aynı hesaba eşlenmeli → Task 1 testi `normalizeUsername` Türkçe harfler.
2. "Test1" ile kayıt, "test1 " ile giriş aynı hesaba girmeli → Task 2 testi `login büyük/küçük harf ve boşluk duyarsız`.
3. Boş alanlarla "Giriş yap" çökmemeli, hata mesajı göstermeli → Task 3 widget testi `boş giriş hata gösterir`.
4. Aynı kullanıcı adıyla ikinci kayıt (çift dokunma dahil) hata vermeli, çökmemeli → Task 2 testi `aynı kullanıcı adı reddedilir`; sqflite tarafında UNIQUE ihlali yakalanır.
5. Çıkıştan sonra geri tuşu kabuğa dönmemeli; girişten sonra geri tuşu girişe dönmemeli → Task 4 widget testi `çıkış yığını temizler`.

---

## Dosya haritası

| Dosya | Sorumluluk |
|---|---|
| `lib/services/auth_rules.dart` | Saf fonksiyonlar: tuz, özet, kullanıcı adı normalleştirme, kayıt doğrulama |
| `lib/models/user.dart` | `User` modeli |
| `lib/services/user_store.dart` | `UserStore` arayüzü + `InMemoryUserStore` (testler için) |
| `lib/services/database_service.dart` | sqflite açılışı, 3 tablonun şeması |
| `lib/services/sqflite_user_store.dart` | `UserStore`'un sqflite uygulaması |
| `lib/services/auth_service.dart` | Kayıt, giriş, oturum, çıkış |
| `lib/app_strings.dart` | Tüm ekran yazıları, 15 hassasiyet adı |
| `lib/widgets/result_card.dart` | Renkli sonuç kartı (demodaki `_ResultCard`'dan) |
| `lib/screens/login_screen.dart`, `register_screen.dart` | Giriş, hesap oluştur |
| `lib/screens/main_shell.dart` | Alt çubuk, Çıkış, sekmeler |
| `lib/screens/home_tab.dart`, `history_tab.dart`, `profile_tab.dart` | Sekme içerikleri |
| `lib/screens/barcode_screen.dart`, `result_screen.dart` | Üstten açılan sayfalar |
| Silinir: `lib/demo/` | Tema demosu |

---

### Task 1: Şifre ve kullanıcı adı kuralları (saf Dart)

**Files:**
- Modify: `pubspec.yaml` (paketler)
- Create: `lib/services/auth_rules.dart`
- Test: `test/auth_rules_test.dart`

**Interfaces:**
- Produces:
  - `String generateSalt()` — 16 rastgele bayt (`Random.secure()`), hex string (32 karakter)
  - `String hashPassword(String password, String salt)` — `sha256.convert(utf8.encode(salt + password)).toString()`
  - `String normalizeUsername(String raw)` — trim; Türkçe küçük harf (önce `İ→i`, `I→ı`, sonra `toLowerCase()`)
  - `enum RegistrationError { usernameTooShort, passwordTooShort, passwordsDoNotMatch }`
  - `RegistrationError? validateRegistration(String username, String password, String confirm)` — kullanıcı adı normalleştirildikten sonra `< 3` ise usernameTooShort; şifre `< 6` ise passwordTooShort; eşit değilse passwordsDoNotMatch; bu sırayla ilk hata
  - `const int minUsernameLength = 3; const int minPasswordLength = 6;`

- [ ] **Step 1: Paketleri ekle** — kullanıcının terminalinde: `flutter pub add sqflite path crypto`. Beklenen: pubspec.yaml'da `sqflite: ^2.4.7`, `path: ^1.9.1`, `crypto: ^3.0.8`.

- [ ] **Step 2: Başarısız testleri yaz** (`test/auth_rules_test.dart`)

```dart
test('aynı tuz ve şifre aynı özeti verir', () {
  expect(hashPassword('Test1234', 'abc'), hashPassword('Test1234', 'abc'));
  expect(hashPassword('Test1234', 'abc').length, 64);
});
test('farklı tuz farklı özet verir', () {
  expect(hashPassword('Test1234', 'a'), isNot(hashPassword('Test1234', 'b')));
});
test('özet şifreyi içermez', () {
  expect(hashPassword('Test1234', 'abc').contains('Test1234'), isFalse);
});
test('tuz 32 hex karakter ve her seferinde farklı', () {
  final a = generateSalt(), b = generateSalt();
  expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
  expect(a, isNot(b));
});
test('normalizeUsername Türkçe harfler', () {
  expect(normalizeUsername('  Test1 '), 'test1');
  expect(normalizeUsername('İREM'), 'irem');
  expect(normalizeUsername('IŞIK'), 'ışık');
});
test('validateRegistration', () {
  expect(validateRegistration('ab', 'Test1234', 'Test1234'), RegistrationError.usernameTooShort);
  expect(validateRegistration(' ab ', 'Test1234', 'Test1234'), RegistrationError.usernameTooShort);
  expect(validateRegistration('test1', '12345', '12345'), RegistrationError.passwordTooShort);
  expect(validateRegistration('test1', 'Test1234', 'Test1235'), RegistrationError.passwordsDoNotMatch);
  expect(validateRegistration('test1', 'Test1234', 'Test1234'), isNull);
});
```

- [ ] **Step 3: Çalıştır, başarısız olduğunu gör** — `flutter test test/auth_rules_test.dart` → derleme hatası (fonksiyonlar yok).
- [ ] **Step 4: `lib/services/auth_rules.dart`'ı yaz** (yukarıdaki imzalar).
- [ ] **Step 5: Testler geçer** — `flutter test test/auth_rules_test.dart` → `All tests passed!`
- [ ] **Step 6: Commit** — `git add pubspec.yaml pubspec.lock lib/services/auth_rules.dart test/auth_rules_test.dart` / `git commit -m "Şifre özeti ve kayıt kuralları eklendi"`

---

### Task 2: Kullanıcı deposu, veritabanı ve AuthService

**Files:**
- Create: `lib/models/user.dart`, `lib/services/user_store.dart`, `lib/services/database_service.dart`, `lib/services/sqflite_user_store.dart`, `lib/services/auth_service.dart`
- Test: `test/auth_service_test.dart`

**Interfaces:**
- Consumes: Task 1'in tüm fonksiyonları.
- Produces:
  - `class User { final int id; final String username; const User({required this.id, required this.username}); }`
  - `class StoredUser { final int id; final String username; final String passwordHash; final String salt; }`
  - `abstract class UserStore { Future<StoredUser?> findByUsername(String normalizedUsername); Future<int?> insert({required String username, required String passwordHash, required String salt}); }` — `insert` kullanıcı adı alınmışsa `null` döner
  - `class InMemoryUserStore implements UserStore` (test ve widget testleri için)
  - `class DatabaseService { static final instance; Future<Database> get database; }` — dosya `okibi.db`, `version: 1`, `onConfigure: PRAGMA foreign_keys = ON`, `onCreate`'te tablolar:
    - `users(id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL, salt TEXT NOT NULL, created_at TEXT NOT NULL)`
    - `profile_selections(user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, sensitivity_id TEXT NOT NULL, PRIMARY KEY(user_id, sensitivity_id))`
    - `scans(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, created_at TEXT NOT NULL, source TEXT NOT NULL, product_name TEXT, status TEXT NOT NULL, findings TEXT NOT NULL, analyzed_text TEXT)`
  - `class SqfliteUserStore implements UserStore` — `insert` `ConflictAlgorithm.abort` ile; `DatabaseException` içinde UNIQUE ihlali → `null`
  - `enum RegisterResult { success, usernameTaken, usernameTooShort, passwordTooShort, passwordsDoNotMatch }`
  - `class AuthService { AuthService(UserStore store); static AuthService instance = AuthService(SqfliteUserStore()); User? get currentUser; Future<RegisterResult> register(String username, String password, String confirm); Future<User?> login(String username, String password); void logout(); }` — `login` başarılıysa `currentUser`'ı ayarlar; `instance` testlerde değiştirilebilir (`static` alan, `final` değil)

- [ ] **Step 1: Başarısız testleri yaz** (`test/auth_service_test.dart`, her testte `AuthService(InMemoryUserStore())`)

```dart
test('kayıt ve doğru şifreyle giriş (K1)', () async {
  expect(await auth.register('test1', 'Test1234', 'Test1234'), RegisterResult.success);
  final user = await auth.login('test1', 'Test1234');
  expect(user?.username, 'test1');
  expect(auth.currentUser?.username, 'test1');
});
test('yanlış şifreyle giriş null döner (K1)', () async {
  await auth.register('test1', 'Test1234', 'Test1234');
  expect(await auth.login('test1', 'yanlis123'), isNull);
  expect(auth.currentUser, isNull);
});
test('olmayan kullanıcı null döner', () async {
  expect(await auth.login('yok', 'Test1234'), isNull);
});
test('aynı kullanıcı adı reddedilir', () async {
  await auth.register('test1', 'Test1234', 'Test1234');
  expect(await auth.register('TEST1', 'Baska1234', 'Baska1234'), RegisterResult.usernameTaken);
});
test('login büyük/küçük harf ve boşluk duyarsız', () async {
  await auth.register('Test1', 'Test1234', 'Test1234');
  expect(await auth.login(' test1 ', 'Test1234'), isNotNull);
});
test('kural hataları RegisterResult olarak döner', () async {
  expect(await auth.register('ab', 'Test1234', 'Test1234'), RegisterResult.usernameTooShort);
});
test('logout oturumu siler', () async {
  await auth.register('test1', 'Test1234', 'Test1234');
  await auth.login('test1', 'Test1234');
  auth.logout();
  expect(auth.currentUser, isNull);
});
```

- [ ] **Step 2: Çalıştır, başarısız** — `flutter test test/auth_service_test.dart`
- [ ] **Step 3: Modeli, `UserStore` + `InMemoryUserStore`'u, `AuthService`'i yaz.** Kayıtta: `validateRegistration` → hata varsa eşleşen `RegisterResult`; yoksa `normalizeUsername`, `generateSalt`, `hashPassword`, `store.insert`; `null` ise `usernameTaken`.
- [ ] **Step 4: `DatabaseService` ve `SqfliteUserStore`'u yaz** (şema yukarıda; `created_at` ISO-8601 `DateTime.now().toIso8601String()`).
- [ ] **Step 5: Testler + analiz** — `flutter test` → hepsi geçer; `flutter analyze` → `No issues found!`
- [ ] **Step 6: Commit** — `git commit -m "Veritabanı şeması ve hesap servisi eklendi"`

---

### Task 3: Yazılar, sonuç kartı, Giriş ve Hesap oluştur ekranları

**Files:**
- Create: `lib/app_strings.dart`, `lib/widgets/result_card.dart`, `lib/screens/login_screen.dart`, `lib/screens/register_screen.dart`
- Modify: `lib/main.dart` (`home: const LoginScreen()`; sayaç sınıfları silinir)
- Delete: `lib/demo/theme_demo_screen.dart`
- Test: `test/widget_test.dart` (yeniden yazılır)

**Interfaces:**
- Consumes: `AuthService.instance`, `RegisterResult`, `AppColors`.
- Produces:
  - `class AppStrings` — `static const` alanlar; en az: `appName='Okibi'`, `username='Kullanıcı adı'`, `password='Şifre'`, `passwordRepeat='Şifre tekrar'`, `login='Giriş yap'`, `createAccount='Hesap oluştur'`, `save='Kaydet'`, `logout='Çıkış'`, `loginError='Kullanıcı adı veya şifre hatalı'`, `usernameTooShort='Kullanıcı adı en az 3 karakter olmalı'`, `passwordTooShort='Şifre en az 6 karakter olmalı'`, `passwordsDoNotMatch='Şifreler uyuşmuyor'`, `usernameTaken='Bu kullanıcı adı alınmış'`, `accountCreated='Hesap oluşturuldu, giriş yapabilirsiniz'`, `saved='Kaydedildi'`, `checkPackage='Ambalajı kendiniz de kontrol edin'`, `sample='Örnek'`; sekme adları `tabHome='Ana sayfa'`, `tabHistory='Geçmiş'`, `tabProfile='Profil'`; `scanLabel='Etiket tara'`, `scanBarcode='Barkod okut'`, `readSampleBarcode='Örnek barkodu oku'`, `String hello(String name) => 'Merhaba, $name'`; ve `static const List<String> sensitivities` = SPEC 5'teki 15 ad sırasıyla: Gluten, Laktoz, Yumurta, Yer fıstığı, Ağaç kuruyemişleri, Soya, Susam, Balık ve kabuklu deniz ürünleri, Hardal ve kereviz, Sülfit, Vegan, Vejetaryen, Helal, Azo boyalar, MSG
  - `enum ResultStatus { safe, caution, danger }` ve `class ResultCard extends StatelessWidget { const ResultCard({required ResultStatus status, required String title, required String detail}); }` — renk/ikon/zemin `status`'tan (`AppColors.safe/caution/danger` + `…Bg`; ikonlar `check_circle_outline`, `error_outline`, `cancel_outlined`)
  - `LoginScreen`, `RegisterScreen` (StatefulWidget). Giriş başarılıysa `Navigator.pushAndRemoveUntil(MainShell, (_) => false)` — `MainShell` Task 4'te; bu task'ta geçici olarak boş bir `MainShell` iskeleti oluşturulur ve Task 4'te doldurulur.

- [ ] **Step 1: Başarısız widget testlerini yaz** (`setUp`: `AuthService.instance = AuthService(InMemoryUserStore());`)

```dart
testWidgets('uygulama Giriş ekranıyla açılır', ...) // find.text('Giriş yap') findsOneWidget; find.text('Okibi · Tema demosu') findsNothing
testWidgets('boş giriş hata gösterir', ...) // tap 'Giriş yap' → find.text('Kullanıcı adı veya şifre hatalı') findsOneWidget
testWidgets('kayıt → giriş → kabuk', ...) // Hesap oluştur'a git, test1/Test1234/Test1234 gir, Kaydet → 'Hesap oluşturuldu, giriş yapabilirsiniz'; Giriş'te aynı bilgilerle giriş → find.byType(MainShell) findsOneWidget
testWidgets('şifreler uyuşmuyorsa uyarı', ...) // 'Şifreler uyuşmuyor'
```

- [ ] **Step 2: Çalıştır, başarısız** — `flutter test test/widget_test.dart`
- [ ] **Step 3: `AppStrings`, `ResultCard`, `LoginScreen`, `RegisterScreen`, geçici `MainShell` yaz; `main.dart`'ı güncelle; `lib/demo/` sil.** Hata mesajları kutuların altında `Text` (renk `AppColors.danger`); başarı mesajı `SnackBar`. Giriş yapılırken düğme devre dışı (çift dokunma).
- [ ] **Step 4: Testler + analiz geçer** — `flutter test`, `flutter analyze`
- [ ] **Step 5: Commit** — `git commit -m "Giriş ve hesap oluşturma ekranları eklendi, tema demosu kaldırıldı"`

---

### Task 4: Ana kabuk, sekmeler, Barkod ve Sonuç sayfaları

**Files:**
- Modify: `lib/screens/main_shell.dart`
- Create: `lib/screens/home_tab.dart`, `history_tab.dart`, `profile_tab.dart`, `barcode_screen.dart`, `result_screen.dart`
- Test: `test/navigation_test.dart`

**Interfaces:**
- Consumes: `AuthService.instance.currentUser`, `AppStrings`, `ResultCard`.
- Produces:
  - `MainShell` (StatefulWidget): `AppBar(leading: IconButton(Icons.logout, tooltip: AppStrings.logout), title: sekme adı)`, `NavigationBar` 3 hedef (ikonlar `home_outlined`, `history`, `person_outline`), gövde `IndexedStack`. Çıkış: `AuthService.instance.logout()` + `pushAndRemoveUntil(LoginScreen)`.
  - `HomeTab`: `AppStrings.hello(kullanıcı adı)`, `FilledButton.icon(Etiket tara)` → `ResultScreen`, `OutlinedButton.icon(Barkod okut)` → `BarcodeScreen`.
  - `BarcodeScreen`: yer tutucu kutu + `Örnek barkodu oku` → `Navigator.pushReplacement(ResultScreen)`.
  - `ResultScreen`: `ResultCard(status: danger, title: 'Uygun değil', detail: 'Buğday unu: gluten içerir.')`, `AppStrings.sample` etiketi, uyarı `AppStrings.checkPackage`.
  - `HistoryTab`: 3 örnek satır (`ListTile`, solda renkli nokta, tarih + ürün adı), dokununca `ResultScreen`.
  - `ProfileTab`: `AppStrings.sensitivities` için `CheckboxListTile`'lar (durum sekme değişince korunur), `Kaydet` → `SnackBar(AppStrings.saved)`.

- [ ] **Step 1: Başarısız testleri yaz** (`test/navigation_test.dart`; `setUp`'ta InMemory servis, `test1` kaydı ve girişi; `pumpWidget(MaterialApp(theme: AppTheme.light(), home: const MainShell()))`)

```dart
testWidgets('sekmeler arası geçiş ve Profil durumu korunur', ...) // Profil'e geç, 'Gluten' işaretle, Geçmiş'e geç, Profil'e dön → Gluten hâlâ işaretli
testWidgets('Etiket tara Sonuç açar', ...) // find.text('Buğday unu: gluten içerir.') findsOneWidget ve find.text('Ambalajı kendiniz de kontrol edin')
testWidgets('Barkod → Örnek barkodu oku → Sonuç', ...)
testWidgets('Geçmiş satırı Sonuç açar', ...)
testWidgets('Profil Kaydet bildirimi', ...) // find.text('Kaydedildi')
testWidgets('çıkış yığını temizler', ...) // logout ikonuna dokun → LoginScreen; tester.pageBack yok / Navigator.canPop false; currentUser null
```

- [ ] **Step 2: Çalıştır, başarısız** — `flutter test test/navigation_test.dart`
- [ ] **Step 3: Ekranları yaz.**
- [ ] **Step 4: Tüm testler + analiz** — `flutter test`, `flutter analyze`
- [ ] **Step 5: Commit** — `git commit -m "Alt sekme çubuğu, Ana sayfa, Geçmiş, Profil, Barkod ve Sonuç ekranları"`

---

### Task 5: SPEC 1.1, CLAUDE.md ve telefonda doğrulama

**Files:**
- Modify: `SPEC.md` (3. bölüm tablo + akış, 8. bölüme kullanıcı adı/şifre kuralları, 9. bölüme `| 1.1 | 16.12.2026 | Ana ekran alt sekme çubuklu yapıya geçti; Profil ve Geçmiş sekme oldu; Çıkış üst şeridin solunda; Profil'de Kaydet bildirim gösterir; hesap kuralları netleşti | Kullanıcı tercihi, daha modern gezinme |`), başlıktaki sürüm 1.1
- Modify: `CLAUDE.md` (Current state: Adım 2+3 tamam; yeni dosya düzeni tek satır)

- [ ] **Step 1: SPEC ve CLAUDE.md'yi güncelle.**
- [ ] **Step 2: Telefonda K1** — kullanıcı VS Code'da F5: test1/Test1234 hesabı aç; yanlış şifre → `Kullanıcı adı veya şifre hatalı`; doğru şifre → Ana sayfa "Merhaba, test1". Uygulamayı tamamen kapatıp aç, yine giriş yapılabiliyor (hesap kalıcı).
- [ ] **Step 3: Telefonda gezinme** — üç sekme, Etiket tara/Barkod/Geçmiş → Sonuç, geri tuşu davranışı, Çıkış (solda) → Giriş, geri tuşu kabuğa dönmez.
- [ ] **Step 4: Commit + push** — `git commit -m "SPEC 1.1: alt sekme çubuğu ve hesap kuralları"`; `git push`

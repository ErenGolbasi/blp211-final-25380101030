# Adım 9 — Geçmiş Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Her etiket/barkod sonucu hesaba kaydedilsin, Geçmiş'te listelensin, aynen açılsın, silinebilsin (K6).

**Architecture:** `ScanRecord` ekranda gösterilen sonucun kopyasıdır. `HistoryStore` arayüzü (sqflite + bellekte). Sonuç ekranına geçen iki yer kaydı ekler; Geçmiş sekmesi depodaki değişikliği dinler.

**Tech Stack:** Flutter 3.47 / Dart 3.13; mevcut `sqflite`; `flutter_test`. Yeni paket yok.

**Spec:** `docs/superpowers/specs/2026-12-23-adim9-gecmis-design.md` (SPEC 1.8)

## Global Constraints

- Yeni paket yok; provider yok; StatefulWidget + setState.
- Ekran yazıları yalnızca `lib/app_strings.dart`; tanımlayıcılar İngilizce, yorumlar kısa Türkçe; acemi biri her satırı anlatabilmeli.
- Şema ve veritabanı sürümü değişmez (`scans` tablosu var). Fotoğraf ve ham metin saklanmaz.
- Her sorgu `user_id` ile sınırlıdır.
- Kaydetme/okuma hatası uygulamayı kapatmaz.

## Review Focus

1. Başka hesabın kaydı silinemez/görülemez (`user_id` her sorguda). Test: Task 1.
2. Bozuk/eski JSON satırı listeyi bozmaz, o satır atlanır. Test: Task 1.
3. Sonuç kaydı başarısız → sonuç ekranı yine açılır. Test: Task 1.
4. Yeni tarama sonrası Geçmiş sekmesi (IndexedStack içinde canlı) yenilenir. Test: Task 2.
5. Boş geçmişte "Tümünü sil" görünmez. Test: Task 2.

---

### Task 1: Kayıt modeli, depo ve otomatik kayıt

**Files:**
- Create: `lib/models/scan_record.dart`, `lib/services/history_store.dart`, `lib/services/sqflite_history_store.dart`
- Modify: `lib/screens/label_scan_screen.dart`, `lib/screens/product_lookup_screen.dart`
- Test: `test/history_store_test.dart`; `test/label_scan_test.dart`, `test/barcode_flow_test.dart` (kayıt beklentileri; diğer mevcut testlerin kurulumuna `HistoryStore.instance = InMemoryHistoryStore()`)

**Interfaces — Produces:**
- `enum ScanSource { label, barcode }`
- `class ScanRecord { final int? id; final DateTime createdAt; final ScanSource source; final String? productName; final ResultStatus status; final List<String> reasons; final List<String> claims; final List<String> footnotes; String toSnapshot(); static ScanRecord? fromRow(Map<String, Object?> row); }` — `toSnapshot` JSON: `{"reasons":[],"claims":[],"footnotes":[]}`; `fromRow` bozuk veride null. `status` sütunu `safe|caution|danger`, `source` `label|barcode`.
- `abstract class HistoryStore { static HistoryStore instance = SqfliteHistoryStore(); ValueListenable<int> get changes; Future<void> add(int userId, ScanRecord record); Future<List<ScanRecord>> list(int userId); /* en yeni önce */ Future<void> delete(int userId, int id); Future<void> clear(int userId); }` ve `InMemoryHistoryStore`.
- `SqfliteHistoryStore`: `scans` tablosu; `findings` = `toSnapshot()`, `analyzed_text` = null; silme `where: 'id = ? AND user_id = ?'`.
- İki ekran, `ResultScreen`'e geçmeden hemen önce `add` çağırır (try/catch; hata yutulur, debug'da yazılır). `claims` = `result.freeClaims`.

- [ ] **Step 1: Failing tests:** ekle → listele en yeni önce; başka `userId` boş ve onun `delete`/`clear`'ı dokunmaz; `toSnapshot`/`fromRow` gidiş-dönüş (Türkçe karakter); bozuk JSON satırı → null; etiket akışı buğday unu → depoda 1 kayıt, status danger, reasons `'Buğday unu: gluten içerir.'`; barkod akışı → `source: barcode`, `productName`; "İçindekiler yok" ve "bulunamadı" → kayıt yok; `add` hata → Sonuç yine açılır.
- [ ] **Step 2–4:** FAIL → uygula → `flutter test`, `flutter analyze` temiz.
- [ ] **Step 5: Commit** `git commit -m "Tarama kaydı: depo ve otomatik kayıt"`.

### Task 2: Geçmiş sekmesi, silme, SPEC 1.8

**Files:**
- Modify: `lib/screens/history_tab.dart`, `lib/screens/result_screen.dart`, `lib/screens/barcode_screen.dart` (yalnız gerekiyorsa), `lib/app_strings.dart`, `SPEC.md`, `CLAUDE.md`
- Test: `test/history_tab_test.dart`; `test/navigation_test.dart` geçmiş testi gerçek kayıtla güncellenir

**Interfaces:**
- Consumes: Task 1.
- Produces: `HistoryTab` (StatefulWidget): `changes`'i dinler; satır = `Dismissible(key: ValueKey(id))` + `ListTile` (renk noktası, ad ya da `AppStrings.labelPhoto` 'Etiket fotoğrafı', `AppStrings.dateTime(createdAt)` → '23 Aralık 2026, 14:10', sağda `Icons.qr_code` / `Icons.document_scanner_outlined`); boşsa `AppStrings.historyEmpty` 'Henüz tarama yok'; doluysa üstte `TextButton` `AppStrings.clearHistory` 'Tümünü sil' → `NoticeDialog` ('Tüm geçmiş silinsin mi?', 'Bu işlem geri alınamaz.', 'Sil' / 'Vazgeç'). Dokununca `ResultScreen(result: AnalysisResult(status, findings: [], unreadable: false, noSensitivitiesSelected: false, freeClaims: claims), reasons:, productName:, footnotes:)`.
- "Örnek" geçmiş satırları, `sampleResult`/`sampleReasons`/`isSample` ve kullanılmayan yazılar silinir.

- [ ] **Step 1: Failing tests:** K6: kayıtlı sonuç → Geçmiş'te satır → dokun → aynı neden satırı ve alt not; kabuğu yeniden aç → satır duruyor; başka hesap → 'Henüz tarama yok'; yana kaydır → kayıt gider (depoda da); Tümünü sil → Vazgeç korur, Sil boşaltır; yeni kayıt eklenince açık sekme yenilenir; `dateTime` biçimi.
- [ ] **Step 2–4:** FAIL → uygula → `flutter test`, `analyze` temiz. SQL'i Python sqlite3 ile doğrula (rapora yaz).
- [ ] **Step 5:** SPEC 1.8 (§3 Geçmiş satırı: silme; değişiklik günlüğü), CLAUDE.md "Current state" (Adım 9). Commit `git commit -m "Geçmiş sekmesi ve silme (Adım 9, SPEC 1.8)"`.

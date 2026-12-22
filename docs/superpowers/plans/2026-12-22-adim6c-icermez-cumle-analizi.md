# Adım 6c — "içermez" için cümle analizi Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** "Domuz kaynaklı hiçbir bileşen içermez" gibi beyanlar kırmızı yapmasın; beyan edilen maddeler Sonuç ekranında "içermez" olarak listelensin.

**Architecture:** İki aşama. Analyzer önce cümlelerdeki olumsuzluk ifadesinden **geriye doğru** yürüyüp olumsuz kelimeleri işaretler (yalnızca tanıdığı kelimelerden geçer), sonra bugünkü kelime eşleştirmesi işaretli kelimeleri atlar. Geçilen parçalar `AnalysisResult.freeClaims` olarak Sonuç ekranına gider.

**Tech Stack:** Flutter 3.47 / Dart 3.13; `flutter_test`. Yeni paket yok.

**Spec:** `docs/superpowers/specs/2026-12-22-adim6c-icermez-cumle-analizi-design.md` (SPEC 1.3)

## Global Constraints

- Yeni paket yok; provider yok. Motor saf Dart, deterministik.
- Ekran yazıları yalnızca `lib/app_strings.dart`; tanımlayıcılar İngilizce, yorumlar kısa Türkçe; acemi biri her satırı anlatabilmeli.
- Emin olunamayan durumda olumsuz SAYMA (yanlış yeşil, yanlış kırmızıdan kötüdür).
- `freeClaims` rengi etkilemez; seçili hassasiyetlerden bağımsızdır.
- Mevcut testler değiştirilmeden geçer.
- Branch `adim6-etiket-tarama`.

## Review Focus

1. OCR noktayı kaçırır, liste ile uyarı birleşir (`"İçindekiler: şeker, süt tozu\nKoruyucu içermez"`) → kırmızı. Test: mevcut.
2. Başlıksız metin (barkod yolu): `"Şeker, süt\nGluten içermez"` → süt kırmızı. Test: Task 1.
3. Uyarı tamamı büyük harf: `"DOMUZ, ALKOL VE JELATİN İÇERMEZ."` → yeşil, 3 beyan. Test: Task 1.
4. Uyarı satıra bölünmüş: `"Domuz kaynaklı\nhiçbir bileşen içermez."` → yeşil. Test: Task 1.
5. Madde hem gerçek içerik hem beyanda: `"İçindekiler: domuz jelatini. Domuz yağı içermez."` → kırmızı. Test: Task 1.

---

### Task 1: Motor — cümle analizi

**Files:**
- Modify: `lib/services/analyzer.dart`, `lib/models/analysis.dart`, `lib/models/dictionary.dart`, `assets/dictionary/tr.json`
- Test: `test/analyzer_test.dart` (yeni `group('içermez: cümle analizi')`)

**Interfaces:**
- Produces: `AnalysisResult.freeClaims` (`List<String>`, varsayılan `const []`, `==`/`hashCode`'a dahil) — ör. `['domuz', 'alkol', 'koruyucu']` (küçük harfli, metindeki yazımla; tekrarsız, metin sırasıyla).
- `Dictionary.claimNouns`, `Dictionary.linkWords` (`List<String>`); `negationWords` artık çok kelimeli ifade içerebilir.

**tr.json:**
- `negationWords`'e ekle: `"kullanılmamıştır", "kullanılmaz", "kullanılmamaktadır", "ihtiva etmez", "ihtiva etmemektedir"`.
- `"linkWords": ["kaynaklı", "kökenli", "türevi", "türevleri", "türevli", "hiçbir", "hiç", "şekilde"]` (tam kelime).
- `"claimNouns": ["koruyucu", "katkı", "madde", "bileşen", "ürün", "gıda", "renklendirici", "boya", "aroma", "tatlandırıcı", "yapay", "ilave", "hayvansal", "trans yağ", "palm yağ", "glikoz şurub"]` (kelime başı).
- `halal`, `vegan`, `vegetarian` keywords'e `"domuz yağ"`.

- [ ] **Step 1: Failing tests** (`r(text, ids)` yardımcısı mevcut):
  - safe: `'Domuz kaynaklı hiçbir bileşen içermez.'`{halal} (`freeClaims == ['domuz kaynaklı hiçbir bileşen']`); `'Domuz, alkol ve koruyucu içermez.'`{halal} (`['domuz','alkol','koruyucu']`); `'Domuz ve domuz türevi katkı maddesi içermez.'`{halal}; `'Ürünümüzde alkol ve domuz kaynaklı madde bulunmamaktadır.'`{halal}; `'Alkol ihtiva etmez.'`{halal}; `'Domuz yağı kullanılmamıştır.'`{halal,vegan}; `'Gluten, laktoz ve yumurta içermez.'`{gluten,lactose,egg} (`['gluten','laktoz','yumurta']`); `'DOMUZ, ALKOL VE JELATİN İÇERMEZ.'`{halal} (3 beyan); `'Domuz kaynaklı\nhiçbir bileşen içermez.'`{halal}.
  - danger: `'İçindekiler: süt tozu, şeker, koruyucu içermez'`{lactose}; `'İçindekiler: şeker, süt tozu. Koruyucu içermez.'`{lactose}; `'İçindekiler: tereyağı katkı maddesi içermez'`{lactose}; `'İçindekiler: un (bitk. yağ), süt tozu, koruyucu içermez'`{lactose}; `'İçindekiler: şeker, süt, gluten içermez'`{lactose}; `'Şeker, süt\nGluten içermez'`{lactose}; `'Süt tozu, gluten içermez'`{lactose}; `'İçindekiler: domuz jelatini. Domuz yağı içermez.'`{halal}.
  - Beyan rengi etkilemez: `'Gluten içermez. Şeker, kakao.'` {} → safe, `freeClaims == ['gluten']`.
- [ ] **Step 2:** `flutter test test/analyzer_test.dart` → FAIL.
- [ ] **Step 3: Uygula.**
  - `_sentenceBreak`: `bitk.`, `vb.`, `vs.`, `min.`, `max.` noktası bölmez: `(?<!\bbitk|\bvb|\bvs|\bmin|\bmax)(?:(?<!\d)\.|\.(?!\d))|[;!?]`.
  - **Liste cümlesi:** içinde `ingredientsMarker` kelimesi ya da `%` geçen cümle (`%` de token olur).
  - `_isNegated`'in "sonraki 3 kelime" kısmı silinir; ek kontrolü (`glutensiz`) kalır. Yerine `analyze` başında bir kez çalışan geriye yürüyüş. Her olumsuzluk ifadesi (tam kelime, art arda) için:

```
j = ifadenin ilk kelimesi - 1; last = olumsuzluk
while j >= 0 ve aynı cümle:
  words[j] ile words[j+1] farklı virgül bölümündeyse: liste cümlesiyse DUR; değilse last = bağ
  words[j] bağlaç {ve, veya, ile, ya, da, de, ne} ya da linkWords ise: last = bağ; j--
  j'de BİTEN en uzun claimNoun varsa ve last != madde: last = ad; j -= uzunluk
  j'de BİTEN en uzun sözlük ifadesi (tüm hassasiyetler) varsa ve last ∈ {olumsuzluk, bağ}: last = madde; j -= uzunluk
  değilse DUR
geçilen kelimeler negated[] işaretlenir
```
  - claimNoun ile sözlük ifadesi aynı uzunlukta biterse claimNoun sayılır.
  - `_findForRule`: eşleşmenin bütün kelimeleri `negated` ise bulgu yok (kelimeler yine `used`).
  - `freeClaims`: geçilen aralık bağlaçlardan ({ve, veya, ile, ya, ne}) ve virgüllerden parçalanır; boş parça atılır; her parça kelimelerin `original` hâliyle boşlukla birleşir.
- [ ] **Step 4:** `flutter test` tümü PASS, `flutter analyze` temiz. Bir kelime testi geçirmiyorsa `tr.json` düzeltilir (test değil).
- [ ] **Step 5: Commit** `git commit -m "Kural motoru: içermez için cümle analizi"`.

### Task 2: Sonuç ekranında "Etikete göre içermiyor" + SPEC 1.3

**Files:**
- Create: `lib/widgets/free_claims.dart`
- Modify: `lib/app_strings.dart`, `lib/screens/result_screen.dart`, `lib/screens/dev_analyze_screen.dart`, `SPEC.md`, `CLAUDE.md`
- Test: `test/result_screen_test.dart`

**Interfaces:**
- Consumes: `AnalysisResult.freeClaims`.
- Produces: `class FreeClaimsList extends StatelessWidget { const FreeClaimsList({super.key, required this.claims}); final List<String> claims; }` — `claims` boşsa `SizedBox.shrink()`; değilse `AppStrings.freeClaimsTitle` başlığı + her biri için `'• ${AppStrings.freeClaim(c)}'`. `ResultCard` ile `checkPackage` arasında durur.
- `AppStrings.freeClaimsTitle = 'Etikete göre içermiyor'`; `static String freeClaim(String words)` → ilk harfi Türkçe büyük + `' içermez'` (mevcut `_capitalize`).

- [ ] **Step 1: Failing tests:** `freeClaims: ['domuz','alkol']` → `find.text('Etikete göre içermiyor')`, `find.text('• Domuz içermez')`, `find.text('• Alkol içermez')`; boş liste → başlık yok; `freeClaim('irmik') == 'İrmik içermez'`.
- [ ] **Step 2:** FAIL. **Step 3:** uygula.
- [ ] **Step 4:** `flutter test` tümü PASS, `flutter analyze` temiz.
- [ ] **Step 5:** SPEC 1.3 (21→22.12.2026): §3 Sonuç satırına "etiketin \"içermez\" dediği maddeler"; §6 renk kuralına "\"… içermez\" beyanları kırmızı yapmaz; emin olunamazsa beyan sayılmaz"; §9'a 1.3 satırı (Neden: "domuz kaynaklı bileşen içermez" yanlışlıkla kırmızıydı). CLAUDE.md "Current state" güncellenir. Commit `git commit -m "Sonuç ekranında içermez beyanları ve SPEC 1.3"`.

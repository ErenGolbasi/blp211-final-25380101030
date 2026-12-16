# Adım 2 (+ Adım 3) – Ekran iskeleti, gezinme, veritabanı ve hesap (tasarım)

Tarih: 16.12.2026 · Durum: **onaylandı** (kullanıcı, 16.12.2026)

## Amaç

SPEC'teki 7 ekranı kurmak, aralarında gezilebilmesini sağlamak ve hesap sistemini gerçekten çalışır hâle getirmek. Kullanıcının isteğiyle planın Adım 3'ü (veritabanı + hesap) bu adıma katıldı: giriş gerçek şifre kontrolü yapar, hesaplar telefonda kalıcıdır. Böylece SPEC K1 bu adımın sonunda geçer.

**Hedef değil:** Profil seçimlerinin kaydı (Adım 4), sözlük ve analiz (Adım 5), kamera/OCR (Adım 6), barkod (Adım 8), gerçek geçmiş (Adım 9). Bu ekranlarda örnek içerik olur.

## Seçilen yaklaşım

| Yaklaşım | Artısı | Eksisi |
|---|---|---|
| A) Üstte ikonlar (Profil, Geçmiş, Çıkış) | SPEC akışıyla birebir, en sade kod | Daha eski tarz |
| **B) Altta sekme çubuğu (seçildi)** | Modern, sekmeler arası tek dokunuş geçiş | SPEC 3. bölüm güncellenmeli, kod biraz daha uzun |

Kullanıcı B'yi seçti; Çıkış üst şeridin **solunda** olacak.

## Ekran ve gezinme düzeni

```
Giriş ⇄ Hesap oluştur
  │ "Giriş yap" (şifre doğruysa; geri tuşuyla Giriş'e dönülmez)
  ▼
┌──────────── Ana kabuk (alt sekme çubuğu) ────────────┐
│ ⎋ Çıkış (solda)                                      │
│  Ana sayfa  │  Geçmiş  │  Profil                      │
└──────────────────────────────────────────────────────┘
  Ana sayfa → "Etiket tara" → Sonuç
  Ana sayfa → "Barkod okut" → Barkod okuma → Sonuç
  Geçmiş → bir satır → Sonuç
  Çıkış → Giriş (yığın temizlenir)
```

- **Sekmeler:** Ana sayfa, Geçmiş, Profil. İkon + yazı. Sekme değişince içerik kaybolmaz.
- **Üstten açılan sayfalar:** Barkod okuma ve Sonuç, sekme çubuğunun üstüne tam ekran açılır, geri tuşuyla kapanır.
- **Çıkış:** Her sekmenin üst şeridinin solunda.

## Ekranların içi

| Ekran | Bu adımda |
|---|---|
| Giriş | Kullanıcı adı, şifre, "Giriş yap", "Hesap oluştur". **Gerçek kontrol:** yanlışsa "Kullanıcı adı veya şifre hatalı" |
| Hesap oluştur | Kullanıcı adı, şifre, şifre tekrar, "Kaydet". **Gerçek kayıt.** Boş alan, şifreler uyuşmuyor, kullanıcı adı alınmış durumlarında uyarı. Başarılıysa "Hesap oluşturuldu" ve Giriş'e döner |
| Ana sayfa | "Merhaba, <kullanıcı adı>", "Etiket tara" (dolu mor), "Barkod okut" (çerçeveli) |
| Barkod okuma | Kamera yerine yer tutucu ve "Örnek barkodu oku" → Sonuç |
| Sonuç | Örnek kırmızı sonuç kartı, riskli maddeler, "Ambalajı kendiniz de kontrol edin" uyarısı |
| Geçmiş | 3 örnek satır (tarih, ürün, renk) |
| Profil | 15 hassasiyetin işaretlenebilir listesi, "Kaydet" → "Kaydedildi" bildirimi (veritabanına yazma Adım 4'te) |

Örnek içerikler ekranda "Örnek" diye işaretli olur.

## Veritabanı ve hesap

- `sqflite` ile telefonda `okibi.db`. Şema SPEC 5'e göre **üç tablonun hepsi şimdiden** kurulur (Claude'un kararı; sonraki adımlarda şema değişikliği gerekmesin diye):
  - `users(id, username UNIQUE, password_hash, salt, created_at)`
  - `profile_selections(user_id, sensitivity_id, PRIMARY KEY(user_id, sensitivity_id))`
  - `scans(id, user_id, created_at, source, product_name, status, findings, analyzed_text)`
- Şifre asla düz yazılmaz: her kullanıcıya rastgele 16 baytlık tuz; `SHA-256(tuz + şifre)` saklanır (`crypto` paketi).
- Kullanıcı adı karşılaştırması büyük/küçük harf duyarsız (Claude'un kararı: "Test1" ile "test1" aynı hesap sayılır). Baştaki/sondaki boşluklar silinir.
- Kurallar (Claude'un kararı, SPEC'i bozmayan makul alt sınırlar): kullanıcı adı en az 3, şifre en az 6 karakter.
- Giriş yapan kullanıcı uygulama açıkken basit bir oturum nesnesinde tutulur (`provider` yok); Çıkış'ta silinir. Otomatik giriş yok (SPEC K2).

## Teknik kararlar (Claude'un kararı)

- Gezinme Flutter'ın kendi `Navigator`'ı ile; ek paket yok. Yeni paketler yalnızca SPEC 6'da izinli olanlar: `sqflite`, `path`, `crypto`.
- Alt çubuk: Material 3 `NavigationBar`; sekmeler `IndexedStack` ile canlı tutulur.
- Giriş→kabuk ve Çıkış→giriş geçişlerinde yığın temizlenir (`pushAndRemoveUntil`).
- Tüm ekran yazıları `lib/app_strings.dart`; 15 hassasiyetin adları şimdilik orada (Adım 5'te sözlüğe taşınır).
- Renkler yalnızca `AppColors` / tema üzerinden; sonuç kartı `lib/widgets/result_card.dart`.
- Dosyalar: `lib/screens/` (her ekran ayrı), `lib/screens/main_shell.dart` (alt çubuk), `lib/services/database_service.dart`, `lib/services/auth_service.dart`, `lib/models/user.dart`.
- Şifre özeti ve doğrulama kuralları ayrı, saf Dart fonksiyonları olur ki telefon olmadan `flutter test` ile denenebilsin. Veritabanının kendisi telefonda denenir (testte sqflite çalıştırmak ek paket ister).
- Tema demosu (`lib/demo/`) silinir; uygulama Giriş ekranıyla açılır.

## SPEC değişikliği (sürüm 1.1)

- 3. bölüm: Ana ekran, alt sekme çubuklu yapı olarak tanımlanır; Profil ve Geçmiş birer sekme; Çıkış üst şeridin solunda; Profil'de "Kaydet" sonrası "Kaydedildi" bildirimi.
- 8. bölüm: kullanıcı adı büyük/küçük harf duyarsız, en az 3 karakter; şifre en az 6 karakter (varsayım).
- 9. bölüm: 1.1 satırı.

## Bitti sayılır

- **K1 geçer:** "test1" / "Test1234" ile hesap açılır; yanlış şifrede uyarı, doğrusunda Ana sayfa.
- Aynı kullanıcı adıyla ikinci hesap açılamaz; uygulama kapanıp açılınca hesap durur.
- Üç sekme arasında geçilir; geri tuşu girişe döndürmez; Çıkış girişe döner.
- Etiket tara → Sonuç, Barkod okut → Barkod → Sonuç, Geçmiş satırı → Sonuç çalışır.
- `flutter analyze` temiz, `flutter test` geçer, telefonda denenmiştir.

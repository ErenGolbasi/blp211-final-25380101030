# Adım 4 — Profil seçimlerinin kaydı (kısa tasarım)

Onay: kullanıcı 20.12.2026'da onayladı.

## Amaç
Profil'deki hassasiyet seçimleri hesaba bağlı olarak telefonda saklansın.
- K2: Gluten + Vegan işaretle, Kaydet, uygulamayı kapat-aç, giriş yap → ikisi de işaretli.
- Senaryo 8: başka hesap bu seçimleri görmez.

## Yaklaşımlar
1. **Seçilen: sabit İngilizce kimlik + Türkçe ad.** Veritabanına `gluten`, `lactose`… yazılır,
   ekranda Türkçe ad görünür. Dil eklemek ve sözlükle eşlemek kolay.
2. Türkçe adı doğrudan yazmak: daha az kod ama ad değişirse eski kayıtlar bozulur, dil eklenemez.
3. Her işarette anında kaydetmek: SPEC kaydı "Kaydet"e bağladığı için uygun değil.

## Tasarım
- `lib/models/sensitivity.dart`: `Sensitivity(id, name)`.
- `AppStrings.sensitivities`: 15 `Sensitivity` (SPEC §5 sırası). Kimlikler:
  gluten, lactose, egg, peanut, tree_nuts, soy, sesame, fish_shellfish, mustard_celery,
  sulfite, vegan, vegetarian, halal, azo_dyes, msg.
- `lib/services/profile_store.dart`: soyut `ProfileStore` (`load(userId)`, `save(userId, ids)`),
  `static ProfileStore instance` (testte değiştirilir) ve `InMemoryProfileStore`.
- `lib/services/sqflite_profile_store.dart`: `save` bir işlem (transaction) içinde o kullanıcının
  eski satırlarını siler, yenileri ekler. `load` o kullanıcının satırlarını okur.
- `ProfileTab`: açılınca giriş yapmış kullanıcının seçimlerini yükler (yüklenirken dönen
  gösterge). Kaydet: yazar, "Kaydedildi" gösterir; hata olursa "Bir sorun oluştu…" ve
  düğme yeniden açılır. Kaydetmeden çıkılırsa değişiklik kaybolur.
- Şema değişmez (profile_selections zaten var). SPEC değişmez.

## Testler (telefonsuz, bellekte depo)
- Kaydet → kabuğu kapatıp yeniden aç → seçimler işaretli.
- Başka hesap → hiçbir kutu işaretli değil.
- Kaydetmeden çıkış → seçim kaybolur.
- Kaydetme hatası → hata mesajı, düğme açık.
- Kimlikler benzersiz ve 15 tane.

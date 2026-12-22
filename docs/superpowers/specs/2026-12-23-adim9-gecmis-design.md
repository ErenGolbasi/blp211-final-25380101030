# Adım 9 — Geçmiş (kısa tasarım)

Durum: onaylandı (23.12.2026).

## Amaç
Her tarama hesabın geçmişine kaydedilsin; uygulama kapatılıp açılınca dursun; kayda dokununca
aynı sonuç açılsın (**K6**, senaryo 8).

## Kararlar
- Kayıt otomatik: etiket ve barkod sonucu gösterilirken. "Ürün bulunamadı", "İçindekiler yok",
  hata ve geliştirme deneme sayfası kaydedilmez.
- Ekranda görülen sonuç olduğu gibi saklanır (renk, neden satırları, "içermiyor" listesi, ürün
  adı, alt notlar). Sözlük sonradan değişse de aynı açılır.
- Fotoğraf ve okunan ham metin saklanmaz (KVKK: gereksiz veri tutulmaz).
- Her hesap yalnız kendi geçmişini görür.
- **Silme (kullanıcı onayladı):** satır yana kaydırılınca o kayıt silinir; üstte "Tümünü sil"
  (onay penceresiyle). SPEC 1.8'e yazılır.

## Geçmiş sekmesi
Satır: renk noktası, ürün adı (etiket taramasında "Etiket fotoğrafı"), tarih-saat
("23 Aralık 2026, 14:10"), sağda barkod ya da etiket simgesi. En yeni üstte. Boşsa
"Henüz tarama yok". "Örnek" satırlar kalkar.

## Yapı
- `lib/models/scan_record.dart`: kayıt ve JSON'a çevirme.
- `lib/services/history_store.dart`: `HistoryStore` (ekle, listele, sil, tümünü sil; değişince
  haber verir), `InMemoryHistoryStore`; `sqflite_history_store.dart`. Mevcut `scans` tablosu
  kullanılır, şema değişmez: görünen sonuç `findings` sütununa JSON olarak, `analyzed_text` boş.
- Kaydetme başarısız olsa da sonuç gösterilir.

## Testler
Bellekte depo ile: K3 sonucu → Geçmiş'te satır → yeniden açınca aynı neden satırları; barkod
sonucu; başka hesap görmez; silme ve tümünü silme; kaydetme hatasında sonuç yine açılır.
SQL sorguları ayrıca kontrol edilir; gerçek veritabanı telefonda (K6).

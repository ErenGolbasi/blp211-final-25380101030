# Kabul testleri (Adım 11)

SPEC §7'deki ölçütlerin sonuçları. Güncelleme: 26.12.2026, uygulama SPEC 2.0 (özellikleri 1.32 ile aynı).

- **Telefon:** TECNO POVA Neo 2, Android 12. **Emülatör:** Pixel_6a.
- "Elle" sütunu, kullanıcının denemeden sonra onay verdiği yeri ve günü gösterir. Onaylar
  özellik özellik verildi; tabloda her ölçütün adımları ayrı ayrı not edilmemişti.
- "Otomatik" sütunu, aynı davranışı denetleyen test dosyasıdır (`flutter test`).

| No | Özellik | Elle | Otomatik | Durum |
|---|---|---|---|---|
| K1 | Hesap | Telefon, 23.12 | `widget_test`, `auth_service_test` | Geçti |
| K2 | Profil | Telefon, 23.12 | `profile_test` | Geçti |
| K3 | Etiket tarama | Telefon, 21.12 ve 26.12; emülatör, 26.12 (örnek etiket) | `label_scan_test`, `analyzer_test` | Geçti |
| K4 | Barkod | Telefon, 26.12 | `barcode_flow_test`, `product_evaluator_test` | Geçti |
| K5 | Barkod bulunamadı, internet yok | Telefon, 23.12 ve 26.12 | `barcode_flow_test`, `off_client_test` | Geçti |
| K6 | Geçmiş | Telefon, 23.12 | `history_tab_test`, `history_store_test` | Geçti |
| K7 | Hesaba eşitleme | Telefon, 23.12 ve 26.12 | yalnız erişim kuralları: `tool/rules_test.mjs` | Geçti |
| K8 | Hesap silme | Telefon, 23.12 ve 26.12 | `widget_test`, `auth_service_test` | Geçti |
| K9 | Güvenli ürünlerim | Telefon, 23.12 | `history_features_test`, `record_check_test` | Geçti |
| K10 | Kendi yasaklı maddelerim | Emülatör, 23.12 | `profile_test`, `wide_list_test` | Geçti |
| K11 | Süt ve laktoz | Emülatör, 23.12 | `wide_list_test` | Geçti |
| K12 | İstatistik | Emülatör, 23.12 | `stats_tab_test`, `scan_stats_test` | Geçti |
| K13 | Galeriden seçme | Emülatör, 23.12 ve 26.12 | `gallery_test`, `photo_crop_test` | Geçti |
| K14 | Sesli okuma | Telefon, 25.12 | `speech_test` | Geçti |
| K15 | Paylaşma | Telefon, 25.12 | `share_test` | Geçti |
| K16 | Tema | Telefon, 25.12 | `theme_test` | Geçti |
| K17 | Coin | Telefon, 25.12 | `wallet_test`, `market_test` | Geçti |
| K18 | Market | Telefon, 25.12 | `market_test` | Geçti |
| K19 | Yazı tipleri | Telefon, 25.12 | `fonts_test` | Geçti |
| K20 | Market sesleri | Telefon, 26.12 | `voice_shop_test` | Geçti |
| K21 | Tanıtım | Telefon, 26.12 | `onboarding_test` | Geçti |
| K22 | Google ile giriş | Telefon, 23.12 | `widget_test`, `auth_service_test` | Geçti ¹ |

¹ Yalnız geliştiricinin kayıtlı imzasıyla derlenen sürümde. K1'in bir parçasıydı, SPEC 1.31'de ayrıldı.

## Cihaz testi

`integration_test/cihaz_test.dart` 26.12.2026'da iki yerde geçti: Android emülatörü (Small_Phone, 720×1280) ve
iPhone 16e simülatörü (GitHub'ın macOS 26 bilgisayarında, `.github/workflows/ios.yml`). Firebase
bağlantısı, tanıtım, barkod sorgusu (Open Food Facts), ML Kit ile yazı okuma ve çeviri, ses çalma ve geçmiş
gerçek cihaz parçalarıyla denendi. Kamera görüntüsü yerine çizilmiş bir etiket ve hazır bir barkod numarası
kullanıldı.

## Gerçek ürün denemesi

- 26.12.2026: Kullanıcı gerçek ürünleri telefonda tarattı ve sonuçların hepsini doğru buldu.
  Ürünlerin adları ve sayısı not edilmedi.
- Aynı gün bir ürün hata gösterdi ve düzeltildi: Eti Karam Gurme (8690526095417) geçmişe Bulgarca
  adıyla kaydediliyordu (SPEC 1.27).
- Bunun üzerine Open Food Facts'teki 738 Türkiye kaydı uygulamanın koduyla tarandı; bozuk
  kayıtlardan doğan hatalar ve yanlış yeşiller düzeltildi (SPEC 1.28).
- K4'teki örnek barkod (8690504158912) 26.12.2026'da Open Food Facts'te duruyordu.

## Bilinen sınırlar

- iPhone sürümü yalnız simülatörde denendi. Simülatörde kamera yoktur; kamerayla tarama ve Google ile giriş gerçek
  iPhone'da denenmedi.
- Open Food Facts'te her Türkiye ürünü yok; olmayanlarda etiket taramasına yönlendirilir.
- Yalnız bir iki maddelik etiketler doğrulanamayıp sarı çıkabilir.

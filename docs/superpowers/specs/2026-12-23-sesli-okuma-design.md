# Sesli okuma (SPEC 1.18)

Durum: kullanıcı onayladı (23.12.2026); altı sesin örneklerini dinleyip beğendi.

## Neden
Kullanıcı sonucu ekrana bakmadan da öğrenmek istiyor. Sesler telefona göre değişmesin, uygulamayla hazır
gelsin; ileride yeni ses eklenebilsin ama bunu yalnız geliştirici ve yetki verdiği kişiler yapabilsin.

## Yollar
- **Hazır kayıtlar (seçildi):** cümleler bilgisayarda bir kez üretilir, uygulama yalnız çalar. İnternet
  istemez, her telefonda aynı ses çıkar. Karşılığında yalnız bilinen cümleler okunur.
- Telefonun kendi sesi (`flutter_tts`): her metni okur, ama ses telefona göre değişir. Kullanıcı istemedi.
- Uygulama içinde yapay zeka sesi: her metni okur, ama uygulamayı yüzlerce MB büyütür.

## Parçalar
- `tool/voices/`: cümleler (`make_phrases.py`), üretim (`generate.py`), yazıya döküp denetleme (`check.py`),
  paketleme (`pack.py`). Yalnız bilgisayarda çalışır, uygulamaya girmez.
- `assets/voices/voices.json`: ses listesi ve cümle kimlikleri; `assets/voices/<ses>/<cümle>.m4a`: kayıtlar.
- `speech_script.dart`: sonuçtan cümle kimlikleri (saf Dart). `ScanRecord.speech` bunları saklar.
- `voice_catalog.dart`: ses listesini okur, bilinmeyen cümle yerine ayrıntıların ekranda olduğunu söyler.
- `speech_player.dart` (audioplayers) ve `speech_settings.dart` (shared_preferences): testte sahteleri var.
- `speech_screen.dart`: kişiyi portresinden seçme ve otomatik okuma ayarı. Sonuç ekranında `SpeechButton`.

## İkinci tur (kullanıcı telefonda denedikten sonra)
Kullanıcı gerçekten bir insan okuyormuş gibi hissetmek istedi:
- Cümleler uzadı ve konuşma diline geçti ("Güzel haber! Bu ürün ... size uygun görünüyor.").
- Ton örneği neşeli bir metin oldu, canlılık ayarı yükseltildi (`generate.py`).
- Üç ton denendi; kullanıcı "neşeli ve normal hızda ama vurgulu" istedi: duygu 1.0 (neşe), cfg 0.3 (vurgu),
  Türkçede paketlerken 1.06 kat hız (`pack.py`), çünkü düşük cfg konuşmayı yavaşlatıyor.
- Cümleler 8'erli gruplar hâlinde üretilir; tek tek üretimde ekran kartı boş bekliyordu.
- Ses listesi yerine portreler (`portraits.py`, kendi çizimimiz): gülümseyen ve konuşan iki kare, ses
  çalarken dönüşümlü gösterilir (`VoiceAvatar`). Dokunmak hem seçer hem dinletir.
- Yanıltıcı olmasın diye ekranda kişilerin gerçek olmadığı yazar.

## Bozuk çıkan kayıtlar
732 kaydın hepsi yazıya dökülünce birebir doğru. Yeniden denemekle düzelmeyenlerde kelime değişti
(`make_phrases.py`): Krebstiere → Krustentiere, Maissirup → Sirup aus Mais, pescetarisch → pesketarisch,
"azo" cümle başından içine. Yalnız yazımı farklı olanlar (sulphites / sulfites) `check.py`'de eşit sayılır.
Puanlar her sesin klasöründe durur ve önce yan dosyaya yazılır; iş yarıda kesilirse bozulmaz.

## Kararlar
- Ayar telefonda durur: hesap belgesinin güvenlik kuralları değişmez, hesapta fazladan veri tutulmaz.
- Çalma hata verirse sonuç ekranı bozulmaz, kısa bir uyarı çıkar.
- Yanlış söylenen uyarı yanlış bilgidir: her kayıt yazıya dökülür, tam doğru olmayan yeniden üretilir.

## Yeni ses ekleme
`tool/voices/voices.json`'a satır, `portraits/` içine iki portre ekle → `generate.py` → `check.py` → `pack.py` → `pubspec.yaml`'a klasörünü yaz.
Yeni dil için önce `make_phrases.py`'a cümleleri ekle.

## Kapsam dışı
Uygulama içinden ses ekleme (yönetici girişi), hız ayarı, ürün adını okuma, gerçek kişilerin sesi.

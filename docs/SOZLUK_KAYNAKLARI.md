# Sözlük kaynakları (`assets/dictionary/tr.json`)

Sunumda "sözlüğü şu kaynaklardan derledik" sorusunun cevabı.

## Ana kaynak
- T.C. Tarım ve Orman Bakanlığı, "Toplu Tüketim Yerlerinde Alerjen Bildirimi":
  https://www.tarimorman.gov.tr/Konu/2023/Toplu_Tuketim_Yerlerinde_Alerjen_Bildirimi
- Dayandığı mevzuat: Türk Gıda Kodeksi Gıda Etiketleme ve Tüketicileri Bilgilendirme Yönetmeliği
  (26.01.2017), **Ek-1: 14 alerjen** (AB 1169/2011 ile uyumlu).

## 14 yasal alerjen → Okibi hassasiyetleri

| Yönetmelik (Ek-1) | Okibi kimliği | Not |
|---|---|---|
| Gluten içeren tahıllar (buğday, kılçıksız buğday, kamut, çavdar, arpa, yulaf, hibritleri) | `gluten` | kamut, spelt, siyez eklendi |
| Kabuklular | `fish_shellfish` | karides, yengeç, ıstakoz, kerevit, "kabuklular" |
| Yumurta | `egg` | |
| Balık | `fish_shellfish` | |
| Yerfıstığı | `peanut` | |
| Soya | `soy` | |
| Süt ve süt ürünleri (laktoz dahil) | `lactose` | |
| Sert kabuklu meyveler (badem, fındık, ceviz, kaju, pikan, Brezilya fındığı, antep fıstığı, makadamya/Queensland fındığı) | `tree_nuts` | kestane listede yok → yalnızca sarı uyarı |
| Kereviz | `mustard_celery` | |
| Hardal | `mustard_celery` | |
| Susam | `sesame` | |
| Kükürt dioksit ve sülfitler (>10 mg/kg SO₂) | `sulfite` | E220–E228; miktar etiketten ölçülemez, adı/kodu geçerse kırmızı |
| Acı bakla (lupin) | — | **Bu sürümde yok** (SPEC §8: sonraki sürüm) |
| Yumuşakçalar | `fish_shellfish` | midye, istiridye, kalamar, ahtapot, salyangoz, deniz tarağı |

## Yönetmelikte olmayan, SPEC'in istediği diyet seçenekleri
`vegan`, `vegetarian`, `halal`, `azo_dyes`, `msg`: kelime ve E kodu listeleri genel gıda katkı
maddesi bilgisine dayanır (E kodu adları: Türk Gıda Kodeksi Gıda Katkı Maddeleri Yönetmeliği).
Kaynağı belli olmayan maddeler (ör. jelatin, E471, "aroma") kırmızı değil **sarı** gösterilir.

## "İçerebilir" uyarıları
Bakanlık sayfasında çapraz bulaşma ("içerebilir") için bir kural yok; bu uyarılar üreticinin
gönüllü beyanıdır. Okibi bunları sarı gösterir.

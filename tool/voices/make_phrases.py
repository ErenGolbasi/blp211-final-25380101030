"""Uygulamanın seslendirebileceği bütün cümleleri üç dilde üretir.

Çıktı: tool/voices/phrases.json -> {"tr": {"found.gluten": "Gluten içerir.", ...}, ...}
Kimlikler dilden bağımsızdır; yeni dil eklemek için yalnız buraya metin yazılır.
Çalıştırma: python tool/voices/make_phrases.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RULES = json.loads((ROOT / "assets/dictionary/tr.json").read_text("utf-8"))["sensitivities"]

# Almancada Krebstiere, Maissirup ve pescetarisch her denemede bozuk söylendi;
# aynı anlamda, düzgün söylenen karşılıkları kullanılır.
# Hassasiyet: (Türkçe, İngilizce, Almanca -i hali, Almanca "von/zu" hali)
NOUNS = {
    "gluten": ("gluten", "gluten", "Gluten", "Gluten"),
    "milk": ("süt", "milk", "Milch", "Milch"),
    "egg": ("yumurta", "egg", "Ei", "Ei"),
    "peanut": ("yer fıstığı", "peanuts", "Erdnüsse", "Erdnüssen"),
    "tree_nuts": ("ağaç kuruyemişi", "tree nuts", "Schalenfrüchte", "Schalenfrüchten"),
    "soy": ("soya", "soy", "Soja", "Soja"),
    "sesame": ("susam", "sesame", "Sesam", "Sesam"),
    "fish": ("balık", "fish", "Fisch", "Fisch"),
    "crustaceans": ("kabuklu deniz ürünü", "crustaceans", "Krustentiere", "Krustentieren"),
    "molluscs": ("yumuşakça", "molluscs", "Weichtiere", "Weichtieren"),
    "mustard": ("hardal", "mustard", "Senf", "Senf"),
    "celery": ("kereviz", "celery", "Sellerie", "Sellerie"),
    "lupin": ("acı bakla", "lupin", "Lupinen", "Lupinen"),
    "sulfite": ("sülfit", "sulphites", "Sulfite", "Sulfiten"),
    "lactose_intolerance": ("laktoz", "lactose", "Laktose", "Laktose"),
    "azo_dyes": ("azo boya", "azo dyes", "Azofarbstoffe", "Azofarbstoffen"),
    "msg": ("glutamat", "glutamate", "Glutamat", "Glutamat"),
    "nitrite": ("nitrit veya nitrat", "nitrite or nitrate", "Nitrit oder Nitrat", "Nitrit oder Nitrat"),
    "palm_oil": ("palm yağı", "palm oil", "Palmöl", "Palmöl"),
    "corn_syrup": ("mısır şurubu", "corn syrup", "Sirup aus Mais", "Sirup aus Mais"),
    "caffeine": ("kafein", "caffeine", "Koffein", "Koffein"),
    "cocoa": ("kakao", "cocoa", "Kakao", "Kakao"),
    "mushroom": ("mantar", "mushrooms", "Pilze", "Pilzen"),
    "yeast": ("maya", "yeast", "Hefe", "Hefe"),
}

# Beslenme biçimleri "içerir" ile söylenmez; kendi cümleleri vardır.
# (beslenme adı, eser miktarda bulunabilecek şey)
DIETS = {
    "vegan": {
        "tr": ("vegan", "hayvansal ürün"),
        "en": ("a vegan diet", "animal products"),
        "de": ("eine vegane Ernährung", "tierischen Produkten"),
    },
    "vegetarian": {
        "tr": ("vejetaryen", "et veya balık"),
        "en": ("a vegetarian diet", "meat or fish"),
        "de": ("eine vegetarische Ernährung", "Fleisch oder Fisch"),
    },
    "pescatarian": {
        "tr": ("pesketaryen", "et"),
        "en": ("a pescatarian diet", "meat"),
        "de": ("eine pesketarische Ernährung", "Fleisch"),
    },
    "halal": {
        "tr": ("helal", "helal olmayan madde"),
        "en": ("a halal diet", "non-halal ingredients"),
        "de": ("eine Halal-Ernährung", "nicht halal Zutaten"),
    },
}

# Cümleler bir insanın ağzından çıkmış gibi yazılır. Çok kısa cümle ("Uygun değil.")
# bozuk seslendirildiği, "içerebilir" ise "içebilir" gibi duyulduğu için kullanılmaz.
# {name}: sesin adı (yalnız örnek cümlede).
COMMON = {
    "tr": {
        "status.safe": "Güzel haber! Bu ürün, seçtiğiniz hassasiyetlere göre size uygun görünüyor.",
        "status.caution": "Bir dakika, burada dikkatli olalım! Bu ürün size uygun olmayabilir.",
        "status.danger": "Dikkat! Bu ürüne baktım ve maalesef size uygun değil!",
        "none": "Kaçınmak istediğiniz maddelerden hiçbirine rastlamadım.",
        "no_selection": "Profilinizde henüz bir hassasiyet seçmemişsiniz. Seçerseniz, ürünleri size göre kontrol edebilirim.",
        "found.own": "Bu ürünün içinde, kendi yasaklı listenize yazdığınız bir madde var!",
        "trace.own": "Küçük bir uyarı! Kendi yasaklı listenizdeki bir madde, bu üründe eser miktarda bulunabilir.",
        "unclear.own": "Yasaklı listenizdeki bir maddeyle ilgili yazıyı net okuyamadım. Lütfen ambalaja bir de siz bakın.",
        "suspicious.lactose_intolerance": "Bu ürünün laktozsuz olduğu belirtilmiş. Yine de lütfen ambalajın üzerinden doğrulayın.",
        # "Azo" cümlenin başında "asıl" gibi duyuldu.
        "unclear.azo_dyes": "Etikette azo boya ile ilgili olabilecek bir yazı var, ama net okuyamadım. Lütfen ambalaja bir de siz bakın.",
        # "Palm yağı" da cümlenin başında "tam yağ" gibi duyuldu.
        "unclear.palm_oil": "Etikette palm yağı ile ilgili olabilecek bir yazı var, ama net okuyamadım. Lütfen ambalaja bir de siz bakın.",
        "note.unreadable": "Yazıyı okuyamadım ya da çok kısa kaldı. Etiketin fotoğrafını yeniden çeker misiniz?",
        "note.unverified": "Okuduğum yazının içindekiler listesi olduğundan emin olamadım.",
        "note.incomplete": "Bu ürünle ilgili içindekiler bilgisi eksik olabilir, bunu da bilmenizi isterim.",
        "stale": "Bir şeyi hatırlatmak isterim! Bu sonuç artık güncel olmayabilir. Lütfen ürünü yeniden tarayın.",
        "details_on_screen": "Merak ettiğiniz bütün ayrıntıları ekranda bulabilirsiniz.",
        "check_package": "Yine de emin olmak için, lütfen ambalajı bir de siz kontrol edin.",
        "sample": "Merhaba, ben {name}! Alışverişte yanınızdayım. Ürünü siz tarayın, içinde ne olduğunu ben size anlatayım!",
    },
    "en": {
        "status.safe": "Good news! Based on the sensitivities you selected, this product looks suitable for you.",
        "status.caution": "Hold on, let's be careful here! This product may not be suitable for you.",
        "status.danger": "Watch out! I checked this product, and unfortunately it is not suitable for you!",
        "none": "I did not find any of the ingredients you want to avoid.",
        "no_selection": "You have not selected any sensitivities in your profile yet. Once you do, I can check products for you.",
        "found.own": "This product contains an ingredient that you wrote on your own banned list!",
        "trace.own": "A small warning! This product may contain traces of an ingredient from your own banned list.",
        "unclear.own": "I could not clearly read the text about an ingredient from your banned list. Please take a look at the package yourself.",
        "suspicious.lactose_intolerance": "This product is labelled as lactose free. Still, please confirm it on the package.",
        "note.unreadable": "I could not read the text, or it was too short. Could you please take the photo again?",
        "note.unverified": "I could not be sure that the text I read is really an ingredients list.",
        "note.incomplete": "I should also mention that the ingredient information for this product may be incomplete.",
        "stale": "Let me remind you of something! This result may be out of date. Please scan the product again.",
        "details_on_screen": "You can find all the details on the screen.",
        "check_package": "Just to be sure, please check the package yourself as well.",
        "sample": "Hello, I'm {name}! I'll be with you while you shop. You scan the product, and I'll tell you what's inside!",
    },
    "de": {
        "status.safe": "Gute Nachrichten! Nach Ihren ausgewählten Unverträglichkeiten sieht dieses Produkt für Sie geeignet aus.",
        "status.caution": "Moment, hier sollten wir vorsichtig sein! Dieses Produkt ist möglicherweise nicht für Sie geeignet.",
        "status.danger": "Achtung! Ich habe dieses Produkt geprüft, und leider ist es nicht für Sie geeignet!",
        "none": "Ich habe keine der Zutaten gefunden, die Sie vermeiden möchten.",
        "no_selection": "Sie haben in Ihrem Profil noch keine Unverträglichkeiten ausgewählt. Danach kann ich die Produkte für Sie prüfen.",
        "found.own": "Dieses Produkt enthält eine Zutat, die Sie auf Ihre eigene Verbotsliste geschrieben haben!",
        "trace.own": "Ein kleiner Hinweis! Dieses Produkt kann Spuren einer Zutat von Ihrer eigenen Verbotsliste enthalten.",
        "unclear.own": "Den Text zu einer Zutat von Ihrer Verbotsliste konnte ich nicht klar lesen. Bitte schauen Sie selbst auf die Verpackung.",
        # "enthält Sellerie" her denemede "c'est la vie" gibi duyuldu.
        "found.celery": "Dieses Produkt wurde mit Sellerie gemacht, und genau das möchten Sie vermeiden!",
        # "Mais enthalten" bitişik söylenip anlaşılmadı.
        "trace.corn_syrup": "Ein kleiner Hinweis! Dieses Produkt kann Spuren von einem Sirup enthalten, der aus Mais gemacht wird.",
        "trace.halal": "Ein kleiner Hinweis! Dieses Produkt kann Spuren von Zutaten enthalten, die nicht halal sind.",
        "suspicious.lactose_intolerance": "Dieses Produkt ist als laktosefrei gekennzeichnet. Bitte prüfen Sie das trotzdem auf der Verpackung.",
        "note.unreadable": "Ich konnte den Text nicht lesen, oder er war zu kurz. Können Sie das Etikett bitte noch einmal fotografieren?",
        "note.unverified": "Ich bin nicht sicher, ob der gelesene Text wirklich eine Zutatenliste ist.",
        "note.incomplete": "Die Angaben zu den Zutaten dieses Produkts sind möglicherweise unvollständig, das möchte ich Ihnen noch sagen.",
        "stale": "Ich möchte Sie an etwas erinnern! Dieses Ergebnis ist möglicherweise veraltet. Bitte scannen Sie das Produkt noch einmal.",
        "details_on_screen": "Alle Einzelheiten finden Sie auf dem Bildschirm.",
        "check_package": "Um ganz sicher zu sein, prüfen Sie bitte auch selbst die Verpackung.",
        "sample": "Hallo, ich bin {name}! Ich begleite Sie beim Einkaufen. Sie scannen das Produkt, und ich erzähle Ihnen, was drin ist!",
    },
}


def capital(text: str) -> str:
    """İlk harfi Türkçe kurala göre büyütür (i -> İ)."""
    first = {"i": "İ", "ı": "I"}.get(text[0], text[0].upper())
    return first + text[1:]


def nouns(lang: str, noun: tuple) -> dict:
    tr, en, acc, dat = noun
    return {
        "tr": {
            "found": f"Bu ürünün içinde, kaçınmak istediğiniz maddelerden biri olan {tr} var!",
            "trace": f"Küçük bir uyarı! Bu üründe eser miktarda {tr} bulunabilir.",
            "unclear": f"{capital(tr)} ile ilgili olabilecek bir yazıyı net okuyamadım. Lütfen ambalaja bir de siz bakın.",
            "suspicious": f"Kaynağı belirtilmemiş bir madde gördüm. İçinde {tr} bulunabilir, dikkatli olun.",
        },
        "en": {
            "found": f"This product contains {en}, and that is something you want to avoid!",
            "trace": f"A small warning! This product may contain traces of {en}.",
            "unclear": f"I could not clearly read some text that may be about {en}. Please take a look at the package yourself.",
            "suspicious": f"I noticed an ingredient of unknown origin. It may contain {en}, so please be careful.",
        },
        "de": {
            "found": f"Dieses Produkt enthält {acc}, und genau das möchten Sie vermeiden!",
            "trace": f"Ein kleiner Hinweis! Dieses Produkt kann Spuren von {dat} enthalten.",
            "unclear": f"Einen Text, in dem es um {acc} gehen könnte, konnte ich nicht klar lesen. Bitte schauen Sie selbst auf die Verpackung.",
            "suspicious": f"Mir ist eine Zutat unbekannter Herkunft aufgefallen. Sie kann {acc} enthalten, seien Sie bitte vorsichtig.",
        },
    }[lang]


def diets(lang: str, name: str, trace: str) -> dict:
    return {
        "tr": {
            "found": f"Bu ürünün içinde, {name} beslenmeye uygun olmayan bir madde var!",
            "trace": f"Küçük bir uyarı! Bu üründe eser miktarda {trace} bulunabilir.",
            "unclear": f"{capital(name)} beslenme için önemli olabilecek bir yazıyı net okuyamadım. Lütfen ambalaja bir de siz bakın.",
            "suspicious": f"Kaynağı belirtilmemiş bir madde gördüm. Bu madde {name} beslenmeye uygun olmayabilir, dikkatli olun.",
        },
        "en": {
            "found": f"This product contains an ingredient that is not suitable for {name}!",
            "trace": f"A small warning! This product may contain traces of {trace}.",
            "unclear": f"I could not clearly read some text that matters for {name}. Please take a look at the package yourself.",
            "suspicious": f"I noticed an ingredient of unknown origin. It may not be suitable for {name}, so please be careful.",
        },
        "de": {
            "found": f"Dieses Produkt enthält eine Zutat, die nicht für {name} geeignet ist!",
            "trace": f"Ein kleiner Hinweis! Dieses Produkt kann Spuren von {trace} enthalten.",
            "unclear": f"Einen Text, der für {name} wichtig ist, konnte ich nicht klar lesen. Bitte schauen Sie selbst auf die Verpackung.",
            "suspicious": f"Mir ist eine Zutat unbekannter Herkunft aufgefallen. Sie ist möglicherweise nicht für {name} geeignet, seien Sie bitte vorsichtig.",
        },
    }[lang]


def main() -> None:
    result = {}
    for lang, common in COMMON.items():
        phrases = dict(common)
        for rule in RULES:
            rule_id = rule["id"]
            texts = (
                diets(lang, *DIETS[rule_id][lang])
                if rule_id in DIETS
                else nouns(lang, NOUNS[rule_id])
            )
            for kind, text in texts.items():
                # Sözlükte şüpheli maddesi olmayan hassasiyet için kayıt gerekmez.
                if kind == "suspicious" and not rule["suspicious"]:
                    continue
                phrases.setdefault(f"{kind}.{rule_id}", text)
        result[lang] = phrases

    ids = [set(phrases) for phrases in result.values()]
    assert all(one == ids[0] for one in ids), "Diller aynı cümleleri içermeli"
    out = Path(__file__).with_name("phrases.json")
    out.write_text(json.dumps(result, ensure_ascii=False, indent=1) + "\n", "utf-8")
    for lang, phrases in result.items():
        letters = sum(map(len, phrases.values()))
        print(f"{lang}: {len(phrases)} cümle, {letters} harf, ~{letters / 14 / 60:.1f} dk")


if __name__ == "__main__":
    main()

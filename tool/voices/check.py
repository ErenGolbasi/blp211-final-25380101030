"""Üretilen sesleri yazıya döküp beklenen cümleyle karşılaştırır.

Çalıştırma (Whisper kurulu Python ile): python check.py <çıktı klasörü> [ses ...]
Her cümlenin en iyi denemesi yazdırılır, bütün puanlar scores.json'a yazılır.
En iyi deneme bile birebir anlaşılmadıysa satır "BAK" ile işaretlenir: yeniden
üretilmeli ya da dinlenmelidir. Yanlış söylenen bir uyarı yanlış bilgi demektir.
"""

import difflib
import glob
import json
import os
import re
import site
import sys
from pathlib import Path

import soundfile as sf

# Windows: ekran kartı kütüphaneleri pip klasöründe durur.
for folder in site.getsitepackages():
    for dll in glob.glob(os.path.join(folder, "nvidia", "*", "bin")):
        os.add_dll_directory(dll)
        os.environ["PATH"] = dll + os.pathsep + os.environ["PATH"]

from faster_whisper import WhisperModel

from common import load_voices, phrases_for


def plain(text: str) -> str:
    text = text.replace("İ", "i").replace("I", "ı" if "ı" in text else "i").lower()
    # Yazım farkı söyleyiş hatası değildir.
    text = text.replace("glüten", "gluten")
    return re.sub(r"[^\w]+", "", text)


def main() -> None:
    out = Path(sys.argv[1])
    model = WhisperModel("large-v3", device="cuda", compute_type="int8_float16")
    score_file = out / "scores.json"
    scores = json.loads(score_file.read_text("utf-8")) if score_file.exists() else {}
    bad = 0
    for voice in load_voices():
        if len(sys.argv) > 2 and voice["id"] not in sys.argv[2:]:
            continue
        phrases = phrases_for(voice)
        best = scores.setdefault(voice["id"], {})
        for path in sorted((out / voice["id"]).glob("*.wav")):
            key, seed = path.stem.rsplit(".", 1)
            want = phrases[key]
            takes = best.setdefault(key, {})
            if takes.get(seed, {}).get("text") == want:
                continue
            segments, _ = model.transcribe(str(path), language=voice["lang"], beam_size=5)
            heard = " ".join(s.text.strip() for s in segments)
            score = difflib.SequenceMatcher(None, plain(want), plain(heard)).ratio()
            length = sf.info(path).duration
            # Harf başına çok uzun ses, metin dışı konuşma ya da takılma demektir.
            if length > 1.5 + len(want) * 0.11:
                score = min(score, 0.5)
            takes[seed] = {"score": score, "sec": length, "heard": heard, "text": want}
            # Yarıda kesilirse kaldığı yerden sürsün.
            score_file.write_text(json.dumps(scores, ensure_ascii=False, indent=1), "utf-8")
        for key, takes in best.items():
            seed, take = max(takes.items(), key=lambda item: item[1]["score"])
            flag = "    " if take["score"] == 1 else "BAK "
            bad += take["score"] < 1
            print(f"{flag}{voice['id']:10} {key:28} {seed} {take['score']:.2f} {take['sec']:4.1f} sn | {take['heard']}", flush=True)
    print("denetlenecek:", bad)


if __name__ == "__main__":
    main()

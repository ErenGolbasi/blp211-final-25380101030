"""Üretim, denetim ve paketlemenin ortak okuyucusu."""

import json
import os
import time
from pathlib import Path

HERE = Path(__file__).parent


def load_voices() -> list:
    return json.loads((HERE / "voices.json").read_text("utf-8"))


def phrases_for(voice: dict) -> dict:
    """Sesin söyleyeceği cümleler; örnek cümleye kendi adı yazılır.
    says: ekrandaki addan farklı söylenen ad (İngilizce Peri "Fairy" der)."""
    phrases = json.loads((HERE / "phrases.json").read_text("utf-8"))[voice["lang"]]
    return {key: text.replace("{name}", voice.get("says", voice["name"])) for key, text in phrases.items()}


def load_scores(out: Path, voice: dict) -> dict:
    """Sesin denetim puanları: {cümle: {deneme: puan bilgisi}}."""
    path = out / voice["id"] / "scores.json"
    return json.loads(path.read_text("utf-8")) if path.exists() else {}


def save_scores(out: Path, voice: dict, scores: dict) -> None:
    # Önce yan dosyaya: yazarken kapanırsa eski puanlar bozulmaz.
    path = out / voice["id"] / "scores.json"
    side = path.with_suffix(".tmp")
    side.write_text(json.dumps(scores, ensure_ascii=False, indent=1), "utf-8")
    # Windows, o anda başka program okuyorsa değiştirmeye izin vermez; biraz beklenir.
    for wait in (0.1, 0.3, 1, 3, 0):
        try:
            return os.replace(side, path)
        except PermissionError:
            if not wait:
                raise
            time.sleep(wait)

"""Üretim, denetim ve paketlemenin ortak okuyucusu."""

import json
from pathlib import Path

HERE = Path(__file__).parent


def load_voices() -> list:
    return json.loads((HERE / "voices.json").read_text("utf-8"))


def phrases_for(voice: dict) -> dict:
    """Sesin söyleyeceği cümleler; örnek cümleye kendi adı yazılır."""
    phrases = json.loads((HERE / "phrases.json").read_text("utf-8"))[voice["lang"]]
    return {key: text.replace("{name}", voice["name"]) for key, text in phrases.items()}

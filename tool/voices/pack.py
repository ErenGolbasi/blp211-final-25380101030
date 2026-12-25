"""En iyi kayıtları uygulamaya paketler: assets/voices/<ses>/<cümle>.m4a

Baştaki ve sondaki sessizlik kırpılır, bütün kayıtlar aynı ses düzeyine getirilir.
Çalıştırma: python pack.py <çıktı klasörü>   (önce check.py; ffmpeg gerekir)
Tam doğru kaydı olmayan cümle varsa durur; --accept ile dinlenip onaylananlar
verilir, ör. --accept tr_ada/found.msg
"""

import argparse
import json
import shutil
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import soundfile as sf

from common import HERE, load_scores, load_voices, phrases_for

ASSETS = HERE.parents[1] / "assets/voices"
# Vurgulu ton Türkçeyi biraz yavaşlatıyor; perde değişmeden normal hıza çekilir.
TEMPO = {"tr": 1.06}


def clean(path: Path) -> tuple:
    audio, rate = sf.read(path)
    frame = rate // 100  # 10 ms
    count = len(audio) // frame
    level = np.sqrt((audio[: count * frame].reshape(count, frame) ** 2).mean(axis=1))
    loud = np.flatnonzero(level > level.max() * 0.03)
    start = max(0, (loud[0] - 5) * frame)
    end = min(len(audio), (loud[-1] + 13) * frame)
    # Konuşulan bölümün ortalaması -19 dB; tepe -1 dB'yi geçmez.
    speech = np.sqrt((level[level > level.max() * 0.1] ** 2).mean())
    gain = min(10 ** (-19 / 20) / speech, 10 ** (-1 / 20) / np.abs(audio).max())
    # Cümleler arasında kısa bir es kalsın.
    return np.concatenate([audio[start:end] * gain, np.zeros(int(rate * 0.18))]), rate


def pack(job: tuple) -> float:
    source, target, tempo = job
    audio, rate = clean(source)
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(rate), "-ac", "1",
         "-i", "-", "-af", f"atempo={tempo}", "-c:a", "aac", "-b:a", "40k", "-movflags", "+faststart", str(target)],
        input=audio.astype("<f4").tobytes(), check=True,
    )
    return len(audio) / rate / tempo


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("out", type=Path)
    parser.add_argument("--accept", nargs="*", default=[])
    args = parser.parse_args()

    voices = load_voices()
    jobs, problems = [], []
    for voice in voices:
        scores = load_scores(args.out, voice)
        for key, text in phrases_for(voice).items():
            takes = scores.get(key, {})
            takes = {seed: t for seed, t in takes.items() if t["text"] == text}
            seed = max(takes, key=lambda s: takes[s]["score"], default=None)
            name = f"{voice['id']}/{key}"
            if seed is None or (takes[seed]["score"] < 1 and name not in args.accept):
                problems.append(name)
                continue
            jobs.append((args.out / voice["id"] / f"{key}.{seed}.wav", ASSETS / voice["id"] / f"{key}.m4a", TEMPO.get(voice["lang"], 1.0)))
    if problems:
        raise SystemExit("Doğru kaydı olmayan cümleler: " + " ".join(problems))

    for voice in voices:  # eski kayıtlar kalmasın
        shutil.rmtree(ASSETS / voice["id"], ignore_errors=True)
        (ASSETS / voice["id"]).mkdir(parents=True)
        shutil.copy(HERE / f"portraits/{voice['id']}.png", ASSETS / voice["id"] / "portrait.png")
        shutil.copy(HERE / f"portraits/{voice['id']}_talk.png", ASSETS / voice["id"] / "portrait_talk.png")
    with ThreadPoolExecutor(8) as pool:
        seconds = sum(pool.map(pack, jobs))
    # locked: marketten alınan ses.
    keys = ("id", "name", "lang", "gender", "about", "locked")
    catalog = {
        "voices": [{k: v[k] for k in keys if k in v} for v in voices],
        "lines": sorted(phrases_for(voices[0])),
    }
    (ASSETS / "voices.json").write_text(json.dumps(catalog, ensure_ascii=False, indent=1) + "\n", "utf-8")
    size = sum(p.stat().st_size for p in ASSETS.rglob("*") if p.is_file())
    print(f"{len(jobs)} kayıt, {seconds / 60:.1f} dk, {size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()

"""Robot ve Peri: var olan bir sesin doğru kayıtlarına efekt uygular (WAV).

voices.json'da "from" yazan ses, o sesin en iyi kayıtlarından yapılır; yalnız
tanıtma cümlesi (sample) kendi adıyla ayrıca üretilmiştir (generate.py → ham/).
Çalıştırma: python effects.py <çıktı klasörü> [--take 2]   (ffmpeg gerekir)
Deneme iki rakamdır: hangi kayıt (1, 2...) ve efektin gücü (1 belirgin, 2 hafif,
3 en hafif). Önce 11, check.py anlamadığı cümleler için 12 ve 13; doğru kaydı
olan cümle atlanır. Hiçbiri olmazsa asıl kayıt yeniden üretilir (generate.py
--voices tr_peri --only tr_peri/found.gluten), ham/ denetlenir, 21, 22, 23
denenir.
"""

import argparse
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from common import load_scores, load_voices, phrases_for


def robot(window: int, voice: float, metal: float, echo: float) -> str:
    # Sesin bütün frekanslarını aynı ana hizalamak tek tonlu "robot" sesi verir;
    # biraz asıl ses eklenir ki kelimeler net kalsın.
    return (
        f"[0]asplit[a][b];[a]afftfilt=real='hypot(re,im)*sin(0)':imag='hypot(re,im)*cos(0)'"
        f":win_size={window}:overlap=0.75,volume={metal}[r];[b]volume={voice}[v];"
        f"[r][v]amix=inputs=2:normalize=0,aecho=0.8:0.7:11|19:{echo}|{echo * 0.6:.2f},"
        "equalizer=f=2600:t=q:w=1:g=4"
    )


def fairy(pitch: float, tempo: float, shine: float) -> str:
    # İnce ses, parlak tizler ve kısa yankı.
    return (
        f"[0]rubberband=pitch={pitch}:tempo={tempo}:formant=shifted,highpass=f=180,"
        f"treble=g=4:f=5000,chorus=0.75:0.8:22|34:{shine}|{shine * 0.8:.2f}:0.35|0.5:0.6|1.1,"
        f"aecho=0.85:0.75:70|140:{shine * 0.7:.2f}|{shine * 0.4:.2f}"
    )


EFFECTS = {
    "robot": {1: robot(1024, 0.4, 1, 0.35), 2: robot(512, 0.55, 0.8, 0.25), 3: robot(512, 0.7, 0.5, 0.15)},
    "fairy": {1: fairy(1.35, 0.98, 0.3), 2: fairy(1.22, 1.0, 0.25), 3: fairy(1.14, 0.95, 0.1)},
}


def sources(out: Path, voice: dict, key: str, text: str) -> list:
    """Cümlenin efekt uygulanabilecek doğru kayıtları: önce asıl sesinki,
    sonra bu ses için ayrıca üretilenler (ham/)."""
    found = []
    for folder, name in ((out, voice["from"]), (out / "ham", voice["id"])):
        takes = load_scores(folder, {"id": name}).get(key, {})
        found += [
            folder / name / f"{key}.{seed}.wav"
            for seed, take in takes.items()
            if take["score"] == 1 and take["text"] == text
        ][: 1 if folder == out else None]
    return found


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("out", type=Path)
    parser.add_argument("--take", type=int, default=11)
    args = parser.parse_args()

    jobs = []
    for voice in load_voices():
        if "from" not in voice:
            continue
        (args.out / voice["id"]).mkdir(parents=True, exist_ok=True)
        scores = load_scores(args.out, voice)
        for key, text in phrases_for(voice).items():
            target = args.out / voice["id"] / f"{key}.{args.take}.wav"
            done = any(t["score"] == 1 and t["text"] == text for t in scores.get(key, {}).values())
            if done or target.exists():
                continue
            index, strength = divmod(args.take, 10)
            takes = sources(args.out, voice, key, text)
            if index <= len(takes):
                jobs.append((takes[index - 1], EFFECTS[voice["effect"]][strength], target))

    def run(job: tuple) -> None:
        source, effect, target = job
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(source), "-filter_complex", effect,
             "-ar", "24000", "-ac", "1", str(target)],
            check=True, stdin=subprocess.DEVNULL,
        )

    with ThreadPoolExecutor(8) as pool:
        list(pool.map(run, jobs))
    print(len(jobs), "kayda efekt uygulandı")


if __name__ == "__main__":
    main()

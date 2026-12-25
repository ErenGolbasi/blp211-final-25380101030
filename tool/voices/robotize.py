"""Robotun ses rengi: robot gibi okunmuş ham kaydın perdesini düzleştirir.

Oyunlardaki robot seslerinin yolu budur: önce tek tonda okunur (vox.py, ham/),
sonra iniş çıkış neredeyse kaldırılır ve ses rengi biraz kalınlaştırılır.
Perde bütün cümlelerde aynıdır; robot her cümlede aynı kalınlıkta konuşur.
Çalıştırma: python robotize.py <çıktı klasörü>   (okibi-vox .venv, pyworld)
"""

import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import pyworld as pw
import soundfile as sf
from scipy.signal import resample_poly

PITCH = 97.0  # Hz, seçilen robotun perdesi
RATE = 32000


def robotize(source: Path, target: Path) -> str:
    audio, rate = sf.read(source)
    audio = resample_poly(audio, RATE, rate).astype("f8")
    pitch, times = pw.harvest(audio, RATE, f0_floor=60, f0_ceil=500)
    pitch = pw.stonemask(audio, pitch, times, RATE)
    color = pw.cheaptrick(audio, pitch, times, RATE)
    noise = pw.d4c(audio, pitch, times, RATE)
    voiced = pitch > 0
    middle = np.median(pitch[voiced])
    # İniş çıkışın yalnız %12'si kalır; konuşma büsbütün cansız olmasın.
    steps = np.log2(np.where(voiced, pitch, middle) / middle) * 0.12
    flat = np.where(voiced, PITCH * 2**steps, 0.0)
    # Ses rengi %7 kalınlaşır: daha iri bir gövde duyulur.
    bins = np.arange(color.shape[1])
    color = np.array([np.interp(bins / 0.93, bins, row) for row in color])
    voice = pw.synthesize(flat, color.copy(order="C"), noise, RATE)
    # Metal gövdenin çok kısa iki yankısı.
    out = voice.copy()
    for ms, share in ((3.1, 0.35), (5.3, 0.25)):
        delay = int(RATE * ms / 1000)
        out[delay:] += share * voice[:-delay]
    sf.write(target, out / np.abs(out).max() * 0.89, RATE)
    return target.name


def main() -> None:
    out = Path(sys.argv[1])
    jobs = []
    for folder in sorted((out / "ham").iterdir()):
        (out / folder.name).mkdir(exist_ok=True)
        jobs += [(p, out / folder.name / p.name) for p in sorted(folder.glob("*.wav")) if not (out / folder.name / p.name).exists()]
    with ProcessPoolExecutor(6) as pool:
        done = list(pool.map(robotize, *zip(*jobs))) if jobs else []
    print(len(done), "kayıt robot sesine çevrildi")


if __name__ == "__main__":
    main()

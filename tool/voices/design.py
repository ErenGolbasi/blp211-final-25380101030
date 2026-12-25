"""Karakter seslerini yazıyla tarif ederek tasarlar (VoxCPM2); kimsenin sesi kopyalanmaz.

Beğenilen kayıt refs/<ses>.flac olur, söylediği metin voices.json'da "ref" yazar.
Çalıştırma: python design.py <çıktı> <grup ya da ad[:deneme]...> [--seeds 1 2]
"""
import argparse, json, sys, time
from pathlib import Path
import numpy as np, soundfile as sf, torch

TR = "Merhaba, ben {n}! Alışverişte yanınızdayım. Dikkat! Bu ürünün içinde gluten var, size uygun değil!"
EN = "Hello, I'm {n}! I'll be with you while you shop. Watch out! This product contains gluten, it is not suitable for you!"
DE = "Hallo, ich bin {n}! Ich begleite Sie beim Einkaufen. Achtung! Dieses Produkt enthält Gluten, es ist nicht für Sie geeignet!"
# ad: (grup, metin, ad, tarif)
CAST = {
 "robot_a": ("robot", TR, "Robot", "A friendly household robot. Synthetic electronic voice, flat monotone pitch, precise clipped syllables, slight metallic resonance, calm and polite"),
 "robot_b": ("robot", TR, "Robot", "A giant heavy machine robot. Extremely deep mechanical male voice, slow, monotone, powerful metallic resonance, no emotion"),
 "robot_c": ("robot", TR, "Robot", "A small cute droid. High-pitched synthetic electronic voice, staccato syllables, playful and curious, artificial and robotic"),
 "robot_d": ("robot", TR, "Robot", "A female spaceship computer AI. Cool, smooth, perfectly even pitch, emotionless, crystal clear, artificial"),
 "peri_a": ("peri", TR, "Peri", "A tiny playful forest fairy. Very high-pitched, light, airy and breathy girlish voice, sing-song melody, giggling, fast and sparkling with joy"),
 "peri_b": ("peri", TR, "Peri", "A gentle magical fairy godmother. Soft, silvery, breathy, dreamy female voice, musical and warm, enchanting like a bedtime story"),
 "peri_c": ("peri", TR, "Peri", "A mischievous little pixie. Squeaky, cheeky, very high cartoon voice, energetic, laughing while speaking, animated film character"),
 "ada_a": ("insan", TR, "Ada", "A lively young woman in her twenties. Bright, warm, smiling voice, very expressive, like a cheerful morning show host"),
 "ada_b": ("insan", TR, "Ada", "A warm young woman with a slightly husky, honeyed voice. Close and friendly like a best friend, expressive, natural laughter in the voice"),
 "kaan_a": ("insan", TR, "Kaan", "A charismatic man in his thirties. Deep, slightly raspy voice, energetic, dramatic emphasis like an excited sports commentator"),
 "kaan_b": ("insan", TR, "Kaan", "A confident man with a rich resonant chest voice. Movie trailer narrator, strong emphasis, warm and heroic"),
 "emma_a": ("insan", EN, "Emma", "A witty young British woman. Crisp British accent, bubbly, playful, lots of pitch variation, smiling"),
 "emma_b": ("insan", EN, "Emma", "A quirky red-haired Irish woman. Lively melodic Irish accent, sparkling and enthusiastic"),
 "george_a": ("insan", EN, "George", "An elderly British professor, seventy years old. Deep gravelly voice, wise, warm, slow storyteller with a twinkle of humour"),
 "george_b": ("insan", EN, "George", "An old posh British butler. Refined, dignified, dry humour, precise articulation, deep mature voice"),
 "lena_a": ("insan", DE, "Lena", "A radiant young German woman. Clear, bubbly, giggly voice, enthusiastic radio host, very expressive"),
 "lena_b": ("insan", DE, "Lena", "A sweet energetic German woman with a bright, slightly nasal, funny and charming voice, cartoon-like expressiveness"),
 "jonas_a": ("insan", DE, "Jonas", "A German man in his forties. Velvety deep baritone, smooth, confident, late-night radio host, intimate and calm"),
 "jonas_b": ("insan", DE, "Jonas", "A big friendly German man with a booming, jovial, hearty voice, laughing, full of life"),
 # kisa ve net tarifler: ilk turda erkekler yeterince kalin cikmadi
 "kaan_c": ("erkek", TR, "Kaan", "Adult man, very deep low-pitched bass voice, warm and confident"),
 "kaan_d": ("erkek", TR, "Kaan", "Middle-aged man, low husky raspy voice, charming, speaking slowly and calmly"),
 "george_c": ("erkek", EN, "George", "Old British man, deep low gravelly voice, slow and wise storyteller"),
 "jonas_c": ("erkek", DE, "Jonas", "Adult man, deep velvety low-pitched voice, calm late-night radio host"),
 "robot_e": ("derin", TR, "Robot", "Robot, very deep low-pitched mechanical male voice, monotone, emotionless, slow"),
}
def main():
    ap = argparse.ArgumentParser(); ap.add_argument("out", type=Path); ap.add_argument("names", nargs="+")
    ap.add_argument("--seeds", nargs="*", type=int, default=[1, 2]); ap.add_argument("--steps", type=int, default=12); ap.add_argument("--cfg", type=float, default=2.2)
    a = ap.parse_args(); a.out.mkdir(parents=True, exist_ok=True); t = time.time()
    from voxcpm import VoxCPM
    m = VoxCPM.from_pretrained(r"C:\Users\Excalibur\AI\okibi-vox\models\VoxCPM2", load_denoiser=False, optimize=False)
    sr = m.tts_model.sample_rate; print("model hazir", round(time.time()-t), "sn", sr, "Hz", next(m.tts_model.parameters()).dtype, round(torch.cuda.memory_reserved()/1e9, 1), "GB", flush=True)
    for name, (group, text, who, style) in CAST.items():
        picked = [int(x.split(':')[1]) for x in a.names if x.startswith(name + ':')]
        if name not in a.names and group not in a.names and not picked: continue
        for s in picked or a.seeds:
            p = a.out / f"{name}.{s}.wav"
            if p.exists(): continue
            t = time.time(); torch.manual_seed(s); np.random.seed(s); w = m.generate(text=f"({style}){text.format(n=who)}", cfg_value=a.cfg, inference_timesteps=a.steps)
            sf.write(p, np.asarray(w), sr); print(name, s, f"{len(w)/sr:.1f} sn ses, {time.time()-t:.0f} sn, en cok {torch.cuda.max_memory_reserved()/1e9:.1f} GB", flush=True)
if __name__ == "__main__": main()

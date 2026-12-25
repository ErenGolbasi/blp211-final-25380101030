"""phrases.json'daki cümleleri voices.json'daki seslerle üretir (WAV).

Önce Kokoro'nun hazır (gerçek kişiye ait olmayan) sesiyle kısa bir örnek
konuşma üretilir; Chatterbox bu tonu alıp cümleyi istenen dilde söyler.

Örnek dinletme:  python generate.py <modeller> <çıktı> --only sample status.danger ...
Bütün cümleler:  python generate.py <modeller> <çıktı>
Her cümle --seeds sayısı kadar söyletilir: <ses>/<cümle>.<deneme>.wav
check.py denemeleri puanlar (scores.json). Tam doğru denemesi olan cümle burada
atlanır; yalnız kalanlar için yeni --seeds ile yeniden çalıştırmak yeter.
"""

import argparse
import time
from pathlib import Path

import numpy as np
import soundfile as sf
import torch

from common import load_scores, load_voices, phrases_for

# Seçilen ton: duygu yüksek (neşeli), cfg düşük (kelimelerin üstüne basar).
EXAGGERATION = 1.0
CFG = 0.3
# Aynı anda üretilen cümle sayısı; 8 cümlede bellek sınıra dayandı.
BATCH = 6
# Tonu bu örnek belirler: neşeli ve vurgulu okunan bir metin sesi canlandırır.
TONE_TEXT = (
    "Oh, hello there! I am so happy to see you today! Guess what? "
    "I have some wonderful news for you, and honestly, I just can't wait to share it! "
    "Are you ready? Then come closer, and listen carefully!"
)


def make_tones(models: Path, out: Path, voices: list) -> None:
    missing = [v for v in voices if not (out / f"{v['tone']}.wav").exists()]
    if not missing:
        return
    from kokoro import KModel, KPipeline

    folder = models / "kokoro"
    model = KModel(
        repo_id="hexgrad/Kokoro-82M",
        config=str(folder / "config.json"),
        model=str(folder / "kokoro-v1_0.pth"),
    ).eval()
    out.mkdir(parents=True, exist_ok=True)
    for voice in missing:
        tone = voice["tone"]
        # Ses adının ilk harfi aksandır: a Amerikan, b İngiliz.
        pipeline = KPipeline(lang_code=tone[0], repo_id="hexgrad/Kokoro-82M", model=model)
        parts = [r.audio.numpy() for r in pipeline(TONE_TEXT, voice=str(folder / f"voices/{tone}.pt"))]
        sf.write(out / f"{tone}.wav", np.concatenate(parts), 24000)
        print("ton", tone, flush=True)


@torch.inference_mode()
def speech_tokens(model, texts: list, lang: str) -> list:
    """Chatterbox'ın T3.inference döngüsünün birden çok cümleyi birlikte üreten hâli.

    Tek tek üretimde ekran kartı çoğunlukla boş bekliyor. Kısa cümlelerin başı
    boşlukla doldurulur ve maskelenir; hesap tek cümlelik üretimle aynıdır.
    """
    from chatterbox.mtl_tts import punc_norm
    from transformers.generation.logits_process import (
        MinPLogitsWarper,
        RepetitionPenaltyLogitsProcessor,
    )

    t3 = model.t3
    start, stop = t3.hp.start_speech_token, t3.hp.stop_speech_token
    first = torch.full((2, 1), start, device="cuda")
    bos = t3.speech_emb(first) + t3.speech_pos_emb.get_fixed_embedding(0)
    rows = []
    for text in texts:
        ids = model.tokenizer.text_to_tokens(punc_norm(text), language_id=lang).to("cuda").long()
        ids = torch.nn.functional.pad(ids, (1, 0), value=t3.hp.start_text_token)
        ids = torch.nn.functional.pad(ids, (0, 1), value=t3.hp.stop_text_token)
        embeds, _ = t3.prepare_input_embeds(
            t3_cond=model.conds.t3, text_tokens=ids.repeat(2, 1), speech_tokens=first, cfg_weight=CFG
        )
        rows.append(torch.cat([embeds, bos], dim=1))  # (metinli, metinsiz) çifti

    longest = max(r.shape[1] for r in rows)
    embeds = torch.zeros(2 * len(rows), longest, rows[0].shape[2], device="cuda")
    mask = torch.zeros(2 * len(rows), longest, dtype=torch.long, device="cuda")
    for i, row in enumerate(rows):
        embeds[2 * i : 2 * i + 2, -row.shape[1] :] = row
        mask[2 * i : 2 * i + 2, -row.shape[1] :] = 1
    position = (mask.cumsum(1) - 1).clamp(min=0)

    repetition, min_p = RepetitionPenaltyLogitsProcessor(1.2), MinPLogitsWarper(0.05)
    said = torch.full((len(rows), 1), start, device="cuda")
    done = torch.zeros(len(rows), dtype=torch.bool, device="cuda")
    past = None
    for step in range(400):  # 16 saniye; takılan cümle burada kesilir
        output = t3.tfmr(
            inputs_embeds=embeds, attention_mask=mask, position_ids=position,
            past_key_values=past, use_cache=True,
        )
        past = output.past_key_values
        logits = t3.speech_head(output.last_hidden_state[:, -1])
        logits = logits[0::2] + CFG * (logits[0::2] - logits[1::2])
        logits = min_p(said, repetition(said, logits) / 0.8)
        token = torch.multinomial(torch.softmax(logits, dim=-1), 1)
        token[done] = stop
        said = torch.cat([said, token], dim=1)
        done |= token[:, 0] == stop
        if done.all():
            break
        embeds = t3.speech_emb(token) + t3.speech_pos_emb.get_fixed_embedding(step + 1)
        embeds = embeds.repeat_interleave(2, dim=0)
        mask = torch.cat([mask, mask.new_ones(len(mask), 1)], dim=1)
        position = position[:, -1:] + 1
    return [row[1:][row[1:] != stop] for row in said]


@torch.inference_mode()
def to_wave(model, tokens) -> np.ndarray:
    wav, _ = model.s3gen.inference(speech_tokens=tokens, ref_dict=model.conds.gen)
    wav = wav.squeeze(0).cpu().numpy()
    # Son parça gürültüdür (Chatterbox da atar); 25 parça = 1 saniye.
    wav = wav[: max(1, len(tokens) - 1) * (model.sr // 25)]
    return model.watermarker.apply_watermark(wav, sample_rate=model.sr)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("models", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--only", nargs="*")
    parser.add_argument("--voices", nargs="*")
    parser.add_argument("--seeds", nargs="*", type=int, default=[1])
    args = parser.parse_args()

    voices = load_voices()
    if args.voices:
        voices = [v for v in voices if v["id"] in args.voices]
    tones = args.out / "tones"
    make_tones(args.models, tones, voices)

    from chatterbox.mtl_tts import ChatterboxMultilingualTTS

    # Bellek taşarsa Windows sistem belleğine geçip sürünür; onun yerine hata versin.
    torch.cuda.set_per_process_memory_fraction(0.92)
    model = ChatterboxMultilingualTTS.from_local(
        args.models / "chatterbox", "cuda", t3_model="v3"
    )
    for voice in voices:
        # Efektli sesin yalnız tanıtma cümlesi üretilir (adı farklı); kalanı
        # effects.py başka sesin doğru kayıtlarından yapar.
        derived = "from" in voice
        folder = args.out / ("ham" if derived else "") / voice["id"]
        folder.mkdir(parents=True, exist_ok=True)
        model.prepare_conditionals(str(tones / f"{voice['tone']}.wav"), exaggeration=EXAGGERATION)
        phrases = phrases_for(voice)
        if derived and not args.only:
            phrases = {"sample": phrases["sample"]}
        # --only gluten kimliği ya da ses/kimlik (ör. tr_peri/found.gluten) alır.
        only = [k.split("/")[-1] for k in args.only or [] if "/" not in k or k.startswith(voice["id"] + "/")]
        scores = load_scores(folder.parent, voice)
        jobs = []
        for key in only if args.only else phrases:
            takes = scores.get(key, {}).values()
            if any(t["score"] == 1 and t["text"] == phrases[key] for t in takes):
                continue
            jobs += [
                (phrases[key], seed, folder / f"{key}.{seed}.wav")
                for seed in args.seeds
                if not (folder / f"{key}.{seed}.wav").exists()
            ]
        jobs.sort(key=lambda job: (job[1], len(job[0])))  # benzer uzunluklar birlikte
        for i in range(0, len(jobs), BATCH):
            part = jobs[i : i + BATCH]
            began = time.time()
            torch.manual_seed(part[0][1])
            tokens = speech_tokens(model, [text for text, _, _ in part], voice["lang"])
            torch.cuda.empty_cache()
            for (_, _, path), row in zip(part, tokens):
                sf.write(path, to_wave(model, row), model.sr)
            memory = torch.cuda.max_memory_reserved() / 1e9
            print(voice["id"], i + len(part), "/", len(jobs), f"{time.time() - began:.0f} sn, en çok {memory:.1f} GB", flush=True)
        print("hazır", voice["id"], flush=True)


if __name__ == "__main__":
    main()

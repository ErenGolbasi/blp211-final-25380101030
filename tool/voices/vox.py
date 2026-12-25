"""VoxCPM2 ile cümle üretimi: seçilen örnek kayıt (refs/) her cümleye ses olur.

Kütüphane cümleleri tek tek üretir ve ekran kartı çoğunlukla boş bekler.
Buradaki say() aynı hesabı birkaç cümle için birlikte yapar: cümlelerin başı
ayrı ayrı okunur, sonra hepsi aynı anda ilerler; uzunluk farkı maskelenir.
Kurulum: C:\\Users\\Excalibur\\AI\\okibi-vox (.venv, models).

Çalıştırma: python vox.py <model> <çıktı> [--voices ...] [--only ...] [--seeds 1 2]
Doğru kaydı olan cümle (scores.json) atlanır. Robotun ham kaydı ham/ içine
yazılır, sesini robotize.py verir.
"""

import argparse
import shutil
import time
from pathlib import Path

import numpy as np
import soundfile as sf
import torch
from einops import rearrange

from common import HERE, load_scores, load_voices, phrases_for

RATE = 48000
BATCH = 14


def _step(lm, x, kv, slot, mask, rope):
    """Dil modelini bütün cümleler için bir adım ilerletir."""
    from voxcpm.modules.minicpm4.model import apply_rotary_pos_emb

    scale = lm.config.scale_depth / len(lm.layers) ** 0.5 if lm.config.use_mup else 1.0
    for layer, (keys, values) in zip(lm.layers, kv):
        attn = layer.self_attn
        h = layer.input_layernorm(x)
        size = h.size(0)
        q = attn.q_proj(h).view(size, 1, attn.num_heads, attn.head_dim).transpose(1, 2)
        k = attn.k_proj(h).view(size, 1, attn.num_key_value_heads, attn.head_dim).transpose(1, 2)
        v = attn.v_proj(h).view(size, 1, attn.num_key_value_heads, attn.head_dim).transpose(1, 2)
        if rope is not None:
            q, k = apply_rotary_pos_emb(q, k, *rope)
        keys[:, :, slot : slot + 1], values[:, :, slot : slot + 1] = k, v
        out = torch.nn.functional.scaled_dot_product_attention(
            q, keys[:, :, : slot + 1], values[:, :, : slot + 1],
            attn_mask=mask[..., : slot + 1], enable_gqa=True,
        )
        x = x + attn.o_proj(out.transpose(1, 2).reshape(size, -1)) * scale
        x = x + layer.mlp(layer.post_attention_layernorm(x)) * scale
    return lm.norm(x)


class Speaker:
    def __init__(self, model_path: str, steps: int = 10, cfg: float = 2.0):
        from voxcpm import VoxCPM

        self.m = VoxCPM.from_pretrained(model_path, load_denoiser=False, optimize=False).tts_model
        # Kütüphanenin 8192 adımlık belleği kullanılmaz; yer açılır.
        self.m.base_lm.kv_cache = self.m.residual_lm.kv_cache = None
        torch.cuda.empty_cache()
        self.steps, self.cfg = steps, cfg

    def voice(self, wav: str, text: str) -> dict:
        """Sesin kimliği: örnek kayıt ve orada söylenen metin."""
        return self.m.build_prompt_cache(prompt_text=text, prompt_wav_path=wav, reference_wav_path=wav)

    def _prefix(self, voice: dict, text: str):
        """[örnek ses][örnek metin + cümle][örnek ses]; model kaldığı yerden sürer."""
        m = self.m
        tokens = torch.tensor([*m.text_tokenizer(voice["prompt_text"] + text), m.audio_start_token], dtype=torch.int32)
        ref_tokens, ref_feats, ref_text, ref_audio = m._make_ref_prefix(voice["ref_audio_feat"], "cpu")
        spoken = voice["audio_feat"]
        blank = torch.zeros((len(tokens), m.patch_size, m.audio_vae.latent_dim))
        pad = torch.zeros(len(spoken), dtype=torch.int32)
        ones, zeros = torch.ones(len(tokens), dtype=torch.int32), torch.zeros(len(tokens), dtype=torch.int32)
        ids = torch.cat([ref_tokens, tokens, pad])
        feats = torch.cat([ref_feats, blank, spoken])
        is_text = torch.cat([ref_text, ones, pad])
        is_audio = torch.cat([ref_audio, zeros, torch.ones(len(spoken), dtype=torch.int32)])
        kind = m._dtype()
        return [t[None].to("cuda") for t in (ids, feats.to(kind), is_text, is_audio)]

    @torch.inference_mode()
    def say(self, voice: dict, texts: list, seed: int) -> list:
        """Cümlelerin sesleri (48 kHz). Süresinde bitmeyen cümle None olur."""
        m = self.m
        torch.manual_seed(seed)
        scale = m.config.lm_config.scale_emb if m.config.lm_config.use_mup else 1.0
        rows = []
        for text in texts:
            ids, feats, is_text, is_audio = self._prefix(voice, text)
            sound = m.enc_to_lm_proj(m.feat_encoder(feats)) * is_audio[..., None]
            x = is_text[..., None] * m.base_lm.embed_tokens(ids) * scale + sound
            h, kv = m.base_lm(inputs_embeds=x, is_causal=True)
            h = m.fsq_layer(h) * is_audio[..., None] + h * is_text[..., None]
            r, kv2 = m.residual_lm(inputs_embeds=m.fusion_concat_proj(torch.cat((h, sound), dim=-1)), is_causal=True)
            rows.append((h[:, -1], r[:, -1], kv, kv2))
        limits = [len(m.text_tokenizer(text)) * 6 + 10 for text in texts]
        lengths = [row[2][0][0].size(2) for row in rows]
        longest, size, total = max(lengths), len(rows), max(lengths) + max(limits) + 1

        def merged(which: int) -> list:
            out = []
            for layer in range(len(rows[0][which])):
                pair = []
                for part in (0, 1):
                    first = rows[0][which][layer][part]
                    box = first.new_zeros(size, first.size(1), total, first.size(3))
                    for i, row in enumerate(rows):
                        box[i, :, : lengths[i]] = row[which][layer][part][0]
                    pair.append(box)
                out.append(tuple(pair))
            return out

        kv, kv2 = merged(2), merged(3)
        hidden = torch.cat([row[0] for row in rows])
        residual = torch.cat([row[1] for row in rows])
        del rows
        starts = torch.tensor(lengths, device="cuda")
        slots = torch.arange(total, device="cuda")
        # Kısa cümlenin sonundaki boş yerler görünmez; yeni adımlar herkese açık.
        mask = ((slots[None] < starts[:, None]) | (slots[None] >= longest))[:, None, None, :]
        before = voice["audio_feat"][-1:].to("cuda", m._dtype()).expand(size, -1, -1)
        made, ends = [], [None] * size
        for t in range(max(limits)):
            both = torch.cat((m.lm_to_dit_proj(hidden), m.res_to_dit_proj(residual)), dim=-1)
            patch = m.feat_decoder(
                mu=both, patch_size=m.patch_size, cond=before.transpose(1, 2).contiguous(),
                n_timesteps=self.steps, cfg_value=self.cfg,
            ).transpose(1, 2)
            made.append(patch)
            before = patch
            stop = m.stop_head(m.stop_actn(m.stop_proj(hidden))).argmax(dim=-1).tolist()
            for i, flag in enumerate(stop):
                if ends[i] is None and t > 2 and flag == 1:
                    ends[i] = t + 1
            if all(end is not None for end in ends):
                break
            embed = m.enc_to_lm_proj(m.feat_encoder(patch.unsqueeze(1)))[:, 0]
            place = starts + t  # cümlenin kendi sırası
            rope = lambda lm: None if lm.rope_emb is None else tuple(c[:, None, None] for c in lm.rope_emb(place))
            hidden = m.fsq_layer(_step(m.base_lm, embed, kv, longest + t, mask, rope(m.base_lm)))
            joined = m.fusion_concat_proj(torch.cat((hidden, embed), dim=-1))
            residual = _step(m.residual_lm, joined, kv2, longest + t, mask, rope(m.residual_lm))
        del kv, kv2
        # Çözücü yumuşak başlasın diye örnek kaydın son üç parçası öne eklenir.
        lead = voice["audio_feat"][-3:].to("cuda", torch.float32)
        made = torch.stack(made, dim=1).to(torch.float32)
        skip = len(lead) * m.patch_size * m._decode_chunk_size
        waves = []
        for i, end in enumerate(ends):
            if end is None or end >= limits[i]:
                waves.append(None)
                continue
            latent = rearrange(torch.cat([lead, made[i, :end]])[None], "b t p d -> b d (t p)")
            waves.append(m.audio_vae.decode(latent)[0, 0, skip:].float().cpu().numpy())
        return waves


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("model")
    parser.add_argument("out", type=Path)
    parser.add_argument("--voices", nargs="*")
    parser.add_argument("--only", nargs="*")
    parser.add_argument("--seeds", nargs="*", type=int, default=[1])
    args = parser.parse_args()

    jobs = []  # (ses, klasör, tohum, [(cümle, deneme)])
    for voice in load_voices():
        if args.voices and voice["id"] not in args.voices:
            continue
        scores, phrases = load_scores(args.out, voice), phrases_for(voice)
        folder = args.out / ("ham" if "effect" in voice else "") / voice["id"]
        folder.mkdir(parents=True, exist_ok=True)
        # Bir sesin bütün denemeleri aynı gruba girebilir: her satır ayrı üretilir.
        takes = [
            (key, seed) for key in args.only or phrases for seed in args.seeds
            if not (folder / f"{key}.{seed}.wav").exists()
            and not any(t["score"] == 1 and t["text"] == phrases[key] for t in scores.get(key, {}).values())
        ]
        takes.sort(key=lambda take: len(phrases[take[0]]))  # benzer uzunluklar birlikte
        jobs += [(voice, folder, takes[i][1] * 1000 + i, takes[i : i + BATCH]) for i in range(0, len(takes), BATCH)]
    total, done, began = sum(len(job[3]) for job in jobs), 0, time.time()
    if not total:
        return print("Üretilecek cümle yok")
    print(f"{total} cümle, model yükleniyor...", flush=True)
    speaker, current, identity = Speaker(args.model), None, None
    began = time.time()
    for voice, folder, seed, takes in jobs:
        phrases = phrases_for(voice)
        if current != voice["id"]:
            current = voice["id"]
            spoken = phrases["sample"] if voice["ref"] == "sample" else voice["ref"]
            identity = speaker.voice(str(HERE / f"refs/{current}.flac"), spoken)
        for (key, take), wave in zip(takes, speaker.say(identity, [phrases[key] for key, _ in takes], seed)):
            if wave is not None:
                sf.write(folder / f"{key}.{take}.wav", wave, RATE)
        done += len(takes)
        left = (time.time() - began) / done * (total - done)
        text = f" {current:9} %{done / total * 100:.0f}  {done}/{total}  kalan {left / 60:.0f} dk"
        room = min(30, shutil.get_terminal_size((80, 20)).columns - len(text) - 4)
        bar = f"[{'#' * int(done / total * room):<{room}}]" if room > 5 else ""
        print("\r\033[2K" + bar + text, end="", flush=True)
    print("\nBITTI", flush=True)


if __name__ == "__main__":
    main()

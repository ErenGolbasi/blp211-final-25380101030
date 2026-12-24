"""Ses modellerini indirir; yarım kalan dosyaya kaldığı yerden devam eder."""

import sys

from huggingface_hub import snapshot_download

target = sys.argv[1]

# Konuşmayı üreten çok dilli model (MIT).
snapshot_download(
    "ResembleAI/chatterbox",
    local_dir=f"{target}/chatterbox",
    allow_patterns=[
        "ve.pt",
        "t3_mtl23ls_v3.safetensors",
        "s3gen.pt",
        "grapheme_mtl_merged_expanded_v1.json",
        "conds.pt",
        "Cangjie5_TC.json",
        "README.md",
    ],
)
# Kadın ve erkek ses tonları (Apache-2.0).
snapshot_download(
    "hexgrad/Kokoro-82M",
    local_dir=f"{target}/kokoro",
    allow_patterns=["config.json", "kokoro-v1_0.pth", "voices/*.pt", "README.md"],
)
print("modeller hazır")

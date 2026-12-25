"""Okibi ikonunu çizer ve bütün boylarda projeye yazar (hazır görsel yok).

Depo kökünden:  python tool/icon/draw.py
Gerekli paket:  pillow
"""
import re
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "android/app/src/main/res"
IOS = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"

N = 2048  # büyük çizilip küçültülür, kenarlar pürüzsüz olur
# Zemin renkleri drawable/ic_launcher_background.xml ile aynı olmalı.
LIGHT, SHADE = (255, 255, 255), (228, 206, 250)
RING_TOP, RING_BOTTOM = (170, 90, 235), (74, 16, 120)
LEAF, VEIN = (62, 190, 116), (222, 255, 234)


def blend(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def background():
    """Sol üstten sağ alta, beyazdan açık lilaya."""
    small = Image.new("RGB", (64, 64))
    for y in range(64):
        for x in range(64):
            small.putpixel((x, y), blend(LIGHT, SHADE, (x + y) / 126))
    return small.resize((N, N), Image.BICUBIC).convert("RGBA")


def lens(width, height):
    """Yaprak biçimi: iki büyük dairenin kesişimi."""
    r = (width**2 / 4 + height**2 / 4) / height
    halves = []
    for cy in (r, height - r):
        half = Image.new("L", (width, height))
        ImageDraw.Draw(half).ellipse((width / 2 - r, cy - r, width / 2 + r, cy + r), fill=255)
        halves.append(half)
    return ImageChops.multiply(*halves)


def mark():
    """Saydam zeminde mor "O" ve yaprağı."""
    image = Image.new("RGBA", (N, N))
    cx, cy = N / 2, N / 2 + 110

    ring = Image.new("L", (N, N))
    d = ImageDraw.Draw(ring)
    d.ellipse((cx - 560, cy - 560, cx + 560, cy + 560), fill=255)
    d.ellipse((cx - 270, cy - 270, cx + 270, cy + 270), fill=0)
    purple = Image.new("RGB", (1, 64))
    for y in range(64):
        purple.putpixel((0, y), blend(RING_TOP, RING_BOTTOM, y / 63))
    image.paste(purple.resize((N, N), Image.BICUBIC), (0, 0), ring)

    w, h = 560, 290
    leaf = Image.new("RGBA", (w, h))
    leaf.paste(LEAF, (0, 0), lens(w, h))
    ImageDraw.Draw(leaf).line((w * .12, h / 2, w * .72, h / 2), fill=VEIN, width=20)
    leaf = leaf.rotate(32, expand=True, resample=Image.BICUBIC)
    image.alpha_composite(
        leaf, (round(cx + 190 - leaf.width / 2), round(cy - 660 - leaf.height / 2))
    )
    return image


def small(image, size):
    return image.resize((size, size), Image.LANCZOS)


def rounded(image, size):
    """Eski Android sürümleri için köşesi yuvarlatılmış tek parça ikon."""
    corner = Image.new("L", (N, N))
    ImageDraw.Draw(corner).rounded_rectangle((0, 0, N - 1, N - 1), N * .23, fill=255)
    result = image.copy()
    result.putalpha(corner)
    return small(result, size)


def layer(image, size):
    """Katmanlı ikonun ön yüzü: telefon kenarları kestiği için ortadaki
    72/108'lik bölüme sığdırılır."""
    canvas = Image.new("RGBA", (N, N))
    inner = small(image, round(N * 72 / 108))
    offset = (N - inner.width) // 2
    canvas.alpha_composite(inner, (offset, offset))
    return small(canvas, size)


def main():
    symbol = mark()
    full = background()
    full.alpha_composite(symbol)
    # Android 13'ün "temalı ikon"u: yalnız biçim önemlidir, rengi telefon verir.
    white = Image.new("RGBA", (N, N), (255, 255, 255, 255))
    white.putalpha(symbol.getchannel("A"))

    for name, scale in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
        folder = RES / f"mipmap-{name}"
        rounded(full, round(48 * scale)).save(folder / "ic_launcher.png", optimize=True)
        layer(symbol, round(108 * scale)).save(folder / "ic_launcher_foreground.png", optimize=True)
        layer(white, round(108 * scale)).save(folder / "ic_launcher_monochrome.png", optimize=True)

    # iPhone ikonları saydam olamaz; boyut dosya adında yazar (60x60@3x → 180).
    for path in IOS.glob("Icon-App-*.png"):
        size, scale = re.search(r"-([\d.]+)x[\d.]+@(\d)x", path.name).groups()
        small(full, round(float(size) * int(scale))).convert("RGB").save(path, optimize=True)


if __name__ == "__main__":
    main()

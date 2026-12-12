#!/usr/bin/env python3
"""Generate dark placeholder PNGs for MaazDB website assets."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "public" / "images"
OUT.mkdir(parents=True, exist_ok=True)

BG = "#101110"
FG = "#E8E9E3"
MUTED = "#777F76"
ACCENT = "#C64232"
BORDER = "#343A34"

SPECS = [
    ("maazdb-dragon.png", 1024, 1024, "transparent"),
    ("maazdb-og.png", 1200, 630, BG),
    ("storage-engine.png", 1800, 1100, BG),
    ("encryption-flow.png", 1600, 1000, BG),
    ("protocol-v2-frame.png", 1800, 900, "transparent"),
]


def get_font(size):
    for candidate in ("DejaVuSansMono.ttf", "consola.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(candidate, size)
        except OSError:
            continue
    return ImageFont.load_default()


def make_placeholder(filename, w, h, bg):
    if bg == "transparent":
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    else:
        img = Image.new("RGB", (w, h), bg)
    draw = ImageDraw.Draw(img)

    if bg != "transparent":
        draw.rectangle([0, 0, w - 1, h - 1], outline=BORDER, width=2)

    title_font = get_font(max(28, min(w, h) // 18))
    size_font = get_font(max(18, min(w, h) // 36))
    label_font = get_font(max(14, min(w, h) // 60))

    title = filename
    size_label = f"{w} x {h}"

    tb = draw.textbbox((0, 0), title, font=title_font)
    tw = tb[2] - tb[0]
    th = tb[3] - tb[1]

    sb = draw.textbbox((0, 0), size_label, font=size_font)
    sw = sb[2] - sb[0]

    cx = w // 2
    cy = h // 2

    draw.text((cx - tw // 2, cy - th - 12), title, fill=FG, font=title_font)
    draw.text((cx - sw // 2, cy + 8), size_label, fill=MUTED, font=size_font)

    stamp = "MAAZDB PLACEHOLDER"
    stb = draw.textbbox((0, 0), stamp, font=label_font)
    stw = stb[2] - stb[0]
    draw.text((cx - stw // 2, h - 40), stamp, fill=ACCENT, font=label_font)

    img.save(OUT / filename, "PNG", optimize=True)


def make_favicons():
    dragon = OUT / "maazdb-dragon.png"
    if not dragon.exists():
        return
    src = Image.open(dragon).convert("RGBA")
    for size, name in (
        (32, "favicon-32.png"),
        (192, "favicon-192.png"),
        (180, "apple-touch-icon.png"),
    ):
        src.resize((size, size), Image.LANCZOS).save(OUT.parent / name, "PNG", optimize=True)


def main():
    for spec in SPECS:
        make_placeholder(*spec)
    make_favicons()


if __name__ == "__main__":
    main()
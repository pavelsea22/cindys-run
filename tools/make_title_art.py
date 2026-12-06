#!/usr/bin/env python3
"""Prepares the title art layers from the ChatGPT originals in assets/source/, and
composes the boot splash from them.

    assets/source/title_background_source.png  wide scenery, no text or characters
    assets/source/title_heroes_source.png       Cindy and Baby Bear, transparent
    assets/source/title_banner_source.png       "Cindy's Run" banner, transparent

Writes assets/title/{background,heroes,banner}.png (trimmed, reduced to 256 colors so
the web build downloads less) and assets/splash.png (1920 x 1080, laid out the way
StartScreen lays out a 16:9 window).

    python3 tools/make_title_art.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "source")
OUT = os.path.join(ROOT, "assets", "title")

# Keep in sync with game/ui/start_screen.gd.
GRASS_TOP = 662 / 823  # where the characters stand, as a fraction of the background height
LANDSCAPE_BG_HEIGHT = 0.8  # the background is at least this much of the screen height
HEROES_HEIGHT = 0.42
BANNER_WIDTH = 0.62
TOP_MARGIN = 0.05
BANNER_GAP = 0.06


def trim(im: Image.Image, pad: int = 4) -> Image.Image:
    a = np.array(im.getchannel("A"))
    ys, xs = np.where(a > 8)
    box = (max(xs.min() - pad, 0), max(ys.min() - pad, 0),
           min(xs.max() + pad + 1, im.width), min(ys.max() + pad + 1, im.height))
    return im.crop(box)


def save_small(im: Image.Image, path: str) -> None:
    if im.mode == "RGBA":
        im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG).save(path, optimize=True)
    else:
        im.quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save(path, optimize=True)
    print(f"{os.path.relpath(path, ROOT)}: {im.size[0]}x{im.size[1]}, {os.path.getsize(path) // 1024} KB")


def splash(bg: Image.Image, heroes: Image.Image, banner: Image.Image, w: int = 1920, h: int = 1080) -> Image.Image:
    s = max(w / bg.width, h * LANDSCAPE_BG_HEIGHT / bg.height)
    bg_w, bg_h = round(bg.width * s), round(bg.height * s)
    out = Image.new("RGBA", (w, h), bg.getpixel((bg.width // 2, 0)) + (255,))
    bg_top = h - bg_h
    out.paste(bg.resize((bg_w, bg_h), Image.LANCZOS).convert("RGBA"), ((w - bg_w) // 2, bg_top))
    grass = bg_top + bg_h * GRASS_TOP
    hh = h * HEROES_HEIGHT
    hw = hh * heroes.width / heroes.height
    heroes_top = grass - hh * 0.96
    hr = heroes.resize((round(hw), round(hh)), Image.LANCZOS)
    out.alpha_composite(hr, (round((w - hw) / 2), round(heroes_top)))
    top = h * TOP_MARGIN
    bw = min(w * BANNER_WIDTH, (heroes_top - top) * banner.width / banner.height)
    bh = bw * banner.height / banner.width
    br = banner.resize((round(bw), round(bh)), Image.LANCZOS)
    gap = min((heroes_top - top - bh) / 2, h * BANNER_GAP)
    out.alpha_composite(br, (round((w - bw) / 2), round(heroes_top - bh - gap)))
    return out.convert("RGB")


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    bg = Image.open(os.path.join(SRC, "title_background_source.png")).convert("RGB")
    heroes = trim(Image.open(os.path.join(SRC, "title_heroes_source.png")).convert("RGBA"))
    banner = trim(Image.open(os.path.join(SRC, "title_banner_source.png")).convert("RGBA"))
    save_small(bg, os.path.join(OUT, "background.png"))
    save_small(heroes, os.path.join(OUT, "heroes.png"))
    save_small(banner, os.path.join(OUT, "banner.png"))
    save_small(splash(bg, heroes, banner), os.path.join(ROOT, "assets", "splash.png"))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Draws the boot splash (assets/splash.png): Cindy and Baby Bear on Level 1's grass under
the title. Godot shows it while the game starts; the web build shows it while downloading.

Everything sits on one pixel grid: the scene is drawn at 240 x 135 "art pixels" (Kenney tiles
are 18 of them) and enlarged 8x to 1920 x 1080; the characters come from their generated
source sheets (tools/make_sprites.py), scaled so their art pixels match.

    python3 tools/make_splash.py
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_sprites  # noqa: E402

ROOT = make_sprites.ROOT
W, H, PX = 240, 135, 8
SKY = (158, 219, 245)
OUTLINE = (38, 53, 61)
TILE = 18
TITLE_FONT = "/usr/share/fonts/truetype/google-fonts/ofl/archivoblack/ArchivoBlack-Regular.ttf"


def tile(sheet, index):
    x, y = index % 20 * TILE, index // 20 * TILE
    return sheet.crop((x, y, x + TILE, y + TILE))


def cloud(draw, x, y, w):
    """A flat pixel cloud like the in-game ones: a wide base with a bump on top."""
    draw.rectangle((x, y + 4, x + w, y + 9), fill=(255, 255, 255))
    draw.rectangle((x + w // 4, y, x + w * 3 // 4, y + 4), fill=(255, 255, 255))
    draw.rectangle((x, y + 9, x + w, y + 10), fill=(214, 236, 248))


def title(text):
    """Chunky pixel title: rendered small without smoothing, then outlined."""
    font = ImageFont.truetype(TITLE_FONT, 22)
    l, t, r, b = font.getbbox(text)
    mask = Image.new("1", (r - l + 6, b - t + 8), 0)  # room for outline and shadow
    ImageDraw.Draw(mask).text((3 - l, 3 - t), text, font=font, fill=1)
    m = np.array(mask)
    ring = np.zeros_like(m)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ring |= np.roll(np.roll(m, dy, 0), dx, 1)
    ring2 = np.roll(ring, 2, 0) | ring  # a drop shadow under the outline
    img = np.zeros(m.shape + (4,), np.uint8)
    img[ring2] = OUTLINE + (255,)
    img[m] = (255, 255, 255, 255)
    img[m & ~np.roll(m, -1, 0)] = (255, 222, 120, 255)  # warm bottom edge on each letter
    return Image.fromarray(img, "RGBA")


def character(cid, frame, flip):
    src = np.array(Image.open(os.path.join(ROOT, "assets/characters/source", cid + "_source.png")).convert("RGBA")).astype(float)
    x0, x1 = make_sprites.frames_of(src)[frame]
    f = make_sprites.clean(src[:, max(0, x0 - 4):x1 + 4])
    ys, xs = np.where(f[..., 3] > 128)
    img = Image.fromarray(f[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.uint8), "RGBA").convert("RGBa")
    s = PX / make_sprites.ART_PIXEL[cid] * 1.5  # a bit bigger than in game: they're the stars here
    img = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS).convert("RGBA")
    return img.transpose(Image.FLIP_LEFT_RIGHT) if flip else img


def main():
    sheet = Image.open(os.path.join(ROOT, "assets/kenney_pixel_platformer/tiles_packed.png")).convert("RGBA")
    scene = Image.new("RGBA", (W, H), SKY + (255,))
    d = ImageDraw.Draw(scene)
    for x, y, w in ((14, 50, 26), (196, 40, 30), (168, 72, 18), (40, 84, 16)):
        cloud(d, x, y, w)
    ground_y = H - 24
    for x in range(-6, W, TILE):
        scene.alpha_composite(tile(sheet, 22), (x, ground_y))
        scene.alpha_composite(tile(sheet, 122), (x, ground_y + TILE))
    for idx, x in ((126, 30), (125, 58), (124, 176), (126, 204)):
        scene.alpha_composite(tile(sheet, idx), (x, ground_y - TILE))
    t = title("Cindy's Run")
    scene.alpha_composite(t, ((W - t.width) // 2, 20))  # below the strip Cover mode crops on wide phones

    big = scene.resize((W * PX, H * PX), Image.NEAREST)
    feet = ground_y * PX + 2 * PX  # stand on the grass, not on the tile's top edge
    cindy = character("cindy", 0, False)
    bear = character("baby_bear", 0, True)  # turned toward Cindy
    big.alpha_composite(cindy, (W * PX // 2 - cindy.width - 30, feet - cindy.height))
    big.alpha_composite(bear, (W * PX // 2 + 30, feet - bear.height))
    out = os.path.join(ROOT, "assets/splash.png")
    big.convert("RGB").save(out)
    print(out, big.size)


if __name__ == "__main__":
    main()

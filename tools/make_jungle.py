#!/usr/bin/env python3
"""Cuts the jungle sheet (assets/source/jungle_source.png) into the art Level 4 uses
(assets/jungle/). Few textures and few draw calls on purpose: it has to run on a children's
tablet in a browser.
  - atlas.png + atlas.json: every tree, plant and rock the game places, in one texture
  - backdrop.png: the whole forest behind the level, baked into one picture that repeats sideways
  - grass.png: a strip of grass that repeats sideways, with grass_left.png / grass_right.png ends
and assets/characters/coconut.png, the coconut the monkeys and the gorilla throw.
"""
import json
import os
import random

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets/jungle")
PIECES = {
    "tree": (11, 4, 538, 371), "palm_vines": (522, 27, 876, 376), "palm": (890, 19, 1218, 372),
    "palm_small": (1195, 60, 1476, 372), "banana_plant": (1463, 110, 1732, 371),
    "monstera": (1706, 182, 1907, 369), "bamboo": (1842, 2, 2158, 364),
    "bush": (25, 386, 299, 535), "bush_red": (314, 387, 580, 537), "bush_purple": (595, 401, 810, 537),
    "paradise": (823, 392, 1037, 542), "bromeliad": (1049, 395, 1238, 544), "fern": (1253, 390, 1513, 547),
    "rock": (1521, 400, 1818, 538), "cave": (1824, 380, 2148, 543),
}
# Level 4's sky (tools/build_levels.gd).
SKY = (168, 219, 184)
BACKDROP = (1536, 330)
# In the backdrop, how far above its bottom edge the trees stand.
FOOT_UP = 30
COCONUT = (1832, 603, 1920, 688)
# The wide ground block, for its grass. (The stones under it are from make_meadow.py.)
BLOCK = (11, 572, 382, 710)
GRASS_BOTTOM = 625


def trimmed(img: Image.Image) -> Image.Image:
    return img.crop(img.getchannel("A").point(lambda a: 255 if a > 30 else 0).getbbox())


def whole(img: Image.Image) -> Image.Image:
    """Without the bits of neighbouring pictures that reach into the cut."""
    a = np.array(img)
    labels, count = ndimage.label(a[:, :, 3] > 30, structure=np.ones((3, 3)))
    sizes = ndimage.sum(np.ones(labels.shape), labels, range(1, count + 1))
    for i, s in enumerate(ndimage.find_objects(labels)):
        at_edge = (s[0].start == 0 or s[1].start == 0 or s[0].stop == labels.shape[0]
                   or s[1].stop == labels.shape[1])
        if at_edge and sizes[i] < sizes.max() * 0.2:
            near = ndimage.binary_dilation(labels == i + 1, iterations=2)
            a[near & ((labels == 0) | (labels == i + 1))] = 0
    return trimmed(Image.fromarray(a))


def grass_strip(src: Image.Image) -> None:
    top = src.crop((0, BLOCK[1], src.width, GRASS_BOTTOM))
    a = np.array(top).astype(float)
    # The cut where the strip meets itself with the least difference.
    seam = min((np.abs(a[:, x0:x0 + 4] - a[:, x0 + w:x0 + w + 4]).mean(), x0, w)
               for x0 in range(40, 90) for w in range(220, 300) if x0 + w < 355)
    _, x0, w = seam
    top.crop((x0, 0, x0 + w, top.height)).save(os.path.join(OUT, "grass.png"), optimize=True)
    top.crop((BLOCK[0], 0, BLOCK[0] + 30, top.height)).save(os.path.join(OUT, "grass_left.png"))
    top.crop((BLOCK[2] - 30, 0, BLOCK[2], top.height)).save(os.path.join(OUT, "grass_right.png"))


def pack(pictures: dict, width: int = 1024, gap: int = 4) -> None:
    places = {}
    x = y = row = 0
    for name, img in sorted(pictures.items(), key=lambda p: -p[1].height):
        if x + img.width > width:
            x, y, row = 0, y + row + gap, 0
        places[name] = [x, y, img.width, img.height]
        x, row = x + img.width + gap, max(row, img.height)
    atlas = Image.new("RGBA", (width, y + row))
    for name, (px, py, _, _) in places.items():
        atlas.paste(pictures[name], (px, py))
    atlas.save(os.path.join(OUT, "atlas.png"), optimize=True)
    with open(os.path.join(OUT, "atlas.json"), "w") as f:
        json.dump(places, f, indent=1, sort_keys=True)


def forest(pictures: dict) -> None:
    rng = random.Random(11)
    w, h = BACKDROP
    out = Image.new("RGBA", BACKDROP)
    floor = h - FOOT_UP

    def row(names: list, strength: float, heights: tuple, spacing: int, foot: int) -> None:
        x, last = 0, ""
        while x < w - spacing // 2:
            name = rng.choice([n for n in names if n != last])
            last = name
            img = pictures[name]
            tall = rng.randint(*heights)
            img = img.resize((img.width * tall // img.height, tall), Image.LANCZOS)
            if rng.random() < 0.5:
                img = img.transpose(Image.FLIP_LEFT_RIGHT)
            # Fade towards the sky: the further back, the paler.
            faded = Image.blend(Image.new("RGB", img.size, SKY), img.convert("RGB"), strength).convert("RGBA")
            faded.putalpha(img.getchannel("A"))
            for dx in (-w, 0, w):
                left = x + dx - img.width // 2
                if left + img.width > 0 and left < w:
                    out.alpha_composite(faded.crop((max(-left, 0), 0, min(img.width, w - left), tall)),
                                        (max(left, 0), foot - tall))
            x += int(spacing * rng.uniform(0.8, 1.2))

    row(["tree", "palm", "bamboo", "palm_small", "palm_vines"], 0.3, (170, 250), 100, floor - 14)
    out.alpha_composite(Image.new("RGBA", (w, h - floor + 14), (120, 177, 137, 255)), (0, floor - 14))
    row(["tree", "palm_vines", "bamboo", "banana_plant", "palm"], 0.55, (140, 230), 210, floor + 6)
    out.alpha_composite(Image.new("RGBA", (w, h - floor - 6), (84, 138, 98, 255)), (0, floor + 6))
    row(["bush", "fern", "monstera", "bush"], 0.55, (30, 52), 56, floor + 20)
    out.save(os.path.join(OUT, "backdrop.png"), optimize=True)


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/source/jungle_source.png")).convert("RGBA")
    os.makedirs(OUT, exist_ok=True)
    pictures = {name: whole(src.crop(box)) for name, box in PIECES.items()}
    pack(pictures)
    forest(pictures)
    trimmed(src.crop(COCONUT)).save(os.path.join(ROOT, "assets/characters/coconut.png"), optimize=True)
    grass_strip(src)


if __name__ == "__main__":
    main()

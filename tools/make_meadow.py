#!/usr/bin/env python3
"""Cuts the meadow sheets (assets/source/meadow_ground_source.png and
meadow_platforms_source.png) into the art Level 1 uses:
  - assets/ground/stones.png: the stone fill, trimmed so it repeats without a seam (the jungle
    uses it too)
  - assets/meadow/grass.png, grass_left.png, grass_right.png: the grass along the ground's top
  - assets/meadow/platform.png: the floating platform
  - assets/meadow/atlas.png + atlas.json: the tufts, flowers and mushrooms
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets/meadow")
FILL = (874, 287, 1297, 709)
OVERLAP = 80
# The long strip: its grass (top outline to just under the scallops) and its two ends.
GRASS_TOP, GRASS_BOTTOM = 62, 144
STRIP_LEFT, STRIP_RIGHT = 22, 2151
PLAIN = (1335, 1712)  # a stretch with no tuft on it
END_WIDTH = 40
TUFTS = {
    "leaves": (404, 14, 533, 76), "leaves_small": (1262, 38, 1330, 76),
    "flowers": (62, 12, 244, 78), "flowers_big": (840, 12, 1018, 78), "flowers_end": (1950, 18, 2084, 78),
}
PLATFORM = (764, 126, 1406, 289)
MARGIN = 10
MUSHROOMS = (1560, 543, 1690, 640)


def cheapest_cut(a: np.ndarray, b: np.ndarray, loop: bool) -> np.ndarray:
    """For two overlapping strips (rows x overlap), the column per row where switching from one
    to the other shows least. With `loop`, the path ends in the column it started in, so a
    picture that already wraps along these rows still does."""
    cost = ((a - b) ** 2).sum(axis=2)
    best_cut, best = None, np.inf
    for start in (range(cost.shape[1]) if loop else [None]):
        total = cost.copy()
        if start is not None:
            total[0] = np.inf
            total[0, start] = cost[0, start]
        for y in range(1, len(cost)):
            prev = total[y - 1]
            total[y] += np.minimum(prev, np.minimum(np.r_[prev[1:], np.inf], np.r_[np.inf, prev[:-1]]))
        end = start if start is not None else int(total[-1].argmin())
        if total[-1, end] >= best:
            continue
        best = total[-1, end]
        best_cut = np.zeros(len(cost), int)
        best_cut[-1] = end
        for y in range(len(cost) - 2, -1, -1):
            lo = max(best_cut[y + 1] - 1, 0)
            best_cut[y] = lo + total[y, lo:best_cut[y + 1] + 2].argmin()
    return best_cut


def wrap_sideways(a: np.ndarray, loop: bool = False) -> np.ndarray:
    """Narrower by OVERLAP, with its right edge flowing into its left edge."""
    width = a.shape[1] - OVERLAP
    out = a[:, :width].copy()
    tail, head = a[:, width:], a[:, :OVERLAP]
    cut = cheapest_cut(tail, head, loop)
    x = np.arange(OVERLAP)[None, :]
    blend = np.clip((x - cut[:, None] + 4) / 8.0, 0, 1)[:, :, None]
    out[:, :OVERLAP] = tail * (1 - blend) + head * blend
    return out


def stones(src: Image.Image) -> None:
    a = np.array(src.crop(FILL).convert("RGB")).astype(float)
    a = wrap_sideways(a)
    a = wrap_sideways(a.transpose(1, 0, 2), loop=True).transpose(1, 0, 2)
    os.makedirs(os.path.join(ROOT, "assets/ground"), exist_ok=True)
    Image.fromarray(a.round().astype(np.uint8)).save(os.path.join(ROOT, "assets/ground/stones.png"), optimize=True)


def only_grass(strip: Image.Image) -> Image.Image:
    """Clears the stones showing under the scallops, so the fill behind shows instead."""
    a = np.array(strip)
    r, g, b = (a[:, :, i].astype(int) for i in range(3))
    green = (g > r - 5) & (g > b + 25) & (g > 70) & (a[:, :, 3] > 0)
    near = np.array(Image.fromarray((green * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(11))) > 0
    low = np.arange(a.shape[0])[:, None] > a.shape[0] * 0.5
    a[low & ~near] = 0
    return Image.fromarray(a)


def grass(src: Image.Image) -> None:
    top = src.crop((0, GRASS_TOP, src.width, GRASS_BOTTOM))
    a = np.array(top).astype(float)
    _, x0, w = min((np.abs(a[:, x:x + 4] - a[:, x + w:x + w + 4]).mean(), x, w)
                   for x in range(PLAIN[0], PLAIN[0] + 90) for w in range(180, 360) if x + w < PLAIN[1])
    only_grass(top.crop((x0, 0, x0 + w, top.height))).save(os.path.join(OUT, "grass.png"), optimize=True)
    only_grass(top.crop((STRIP_LEFT, 0, STRIP_LEFT + END_WIDTH, top.height))).save(os.path.join(OUT, "grass_left.png"))
    only_grass(top.crop((STRIP_RIGHT - END_WIDTH, 0, STRIP_RIGHT, top.height))).save(os.path.join(OUT, "grass_right.png"))


def mushrooms(src: Image.Image) -> Image.Image:
    """Traced by hand: they are drawn over the stones."""
    x0, y0 = MUSHROOMS[:2]
    big = Image.new("L", (src.width * 2, src.height * 2))
    d = ImageDraw.Draw(big)
    for shape in [
        [(1564, 592), (1566, 577), (1574, 562), (1590, 550), (1608, 546), (1628, 550), (1644, 563),
         (1655, 580), (1655, 592), (1640, 597), (1630, 596), (1630, 612), (1636, 636), (1594, 636),
         (1595, 612), (1592, 596), (1572, 597)],
        [(1636, 613), (1640, 600), (1652, 591), (1664, 589), (1678, 595), (1686, 608), (1684, 618),
         (1671, 620), (1672, 637), (1642, 637), (1644, 620), (1636, 618)],
    ]:
        d.polygon([(x * 2, y * 2) for x, y in shape], fill=255)
    out = src.copy()
    out.putalpha(big.resize(src.size, Image.LANCZOS))
    return out.crop(MUSHROOMS).crop(out.crop(MUSHROOMS).getchannel("A").getbbox())


def pack(pictures: dict, gap: int = 4) -> None:
    places, x = {}, 0
    for name, img in pictures.items():
        places[name] = [x, 0, img.width, img.height]
        x += img.width + gap
    atlas = Image.new("RGBA", (x, max(i.height for i in pictures.values())))
    for name, img in pictures.items():
        atlas.paste(img, (places[name][0], 0))
    atlas.save(os.path.join(OUT, "atlas.png"), optimize=True)
    with open(os.path.join(OUT, "atlas.json"), "w") as f:
        json.dump(places, f, indent=1, sort_keys=True)


def main() -> None:
    ground = Image.open(os.path.join(ROOT, "assets/source/meadow_ground_source.png")).convert("RGBA")
    platforms = Image.open(os.path.join(ROOT, "assets/source/meadow_platforms_source.png")).convert("RGBA")
    os.makedirs(OUT, exist_ok=True)
    stones(ground)
    grass(ground)
    # A clear margin: the ground is drawn with repeating textures, which would otherwise wrap
    # the platform's bottom outline round to its top.
    platform = platforms.crop(PLATFORM)
    padded = Image.new("RGBA", (platform.width, platform.height + 2 * MARGIN))
    padded.paste(platform, (0, MARGIN))
    padded.save(os.path.join(OUT, "platform.png"), optimize=True)
    pictures = {}
    for name, box in TUFTS.items():
        img = ground.crop(box)
        pictures[name] = img.crop(img.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox())
    pictures["mushrooms"] = mushrooms(platforms)
    pack(pictures)


if __name__ == "__main__":
    main()

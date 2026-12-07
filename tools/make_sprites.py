#!/usr/bin/env python3
"""Turns a generated character sheet into the sprite sheet the game uses.

Input: assets/characters/source/<id>_source.png — one row of 8 frames on a transparent
background (idle 1, idle 2, run 1-4, jump, fall), character facing right, as made by
an image generator (the prompt is in docs/art.md).
Output: assets/characters/<id>.png — 8 cells of CELL texels each, character feet on the
bottom edge, head centered, drop shadows removed.

The generator's "pixels" are not on a true grid, so instead of reducing to one texel per
art pixel (which mangles eyes) we keep ~4 texels per game unit and let Godot scale the
sprite down smoothly (CharacterLook draws it at 1/TEXELS_PER_UNIT).

    python3 tools/make_sprites.py cindy baby_bear piggy
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEXELS_PER_UNIT = 4
# Size of one art pixel in the source, in game units: the art pixel becomes one game unit.
ART_PIXEL = {"cindy": 10.35, "baby_bear": 10.4, "piggy": 5.8}
CELL = (32 * TEXELS_PER_UNIT, 44 * TEXELS_PER_UNIT)  # 32 x 44 game units per frame
# Characters with another frame size (game units), and those centered on the whole body
# rather than the head (a pig's head is at the front, so centering on it shifts the body).
CELLS = {"piggy": (52 * TEXELS_PER_UNIT, 36 * TEXELS_PER_UNIT)}
CENTER_ON_BODY = {"piggy"}


def frames_of(im):
    alpha = im[..., 3] > 128
    cols = alpha.sum(0)
    runs, start = [], None
    for x, n in enumerate(list(cols) + [0]):
        if n > 3 and start is None:
            start = x
        elif n <= 3 and start is not None:
            if x - start > 60:  # ignore specks
                runs.append((start, x))
            start = None
    return runs


def clean(frame):
    """Removes the gray drop shadow under the feet and stray specks."""
    rgb, a = frame[..., :3], frame[..., 3]
    h = frame.shape[0]
    rows = np.where((a > 128).sum(1) > 3)[0]
    bottom = rows.max()
    sat = rgb.max(-1) - rgb.min(-1)
    lum = rgb.mean(-1)
    near_bottom = np.arange(h)[:, None] > bottom - 26
    shadow = near_bottom & (sat < 30) & (lum > 60) & (lum < 160)
    frame = frame.copy()
    frame[shadow] = 0
    frame[frame[..., 3] < 40] = 0
    return frame


def build(cid):
    src = np.array(Image.open(os.path.join(ROOT, "assets/characters/source", cid + "_source.png")).convert("RGBA")).astype(float)
    runs = frames_of(src)
    assert len(runs) == 8, f"{cid}: expected 8 frames, found {len(runs)}"
    scale = TEXELS_PER_UNIT / ART_PIXEL[cid]
    cell = CELLS.get(cid, CELL)
    sheet = Image.new("RGBA", (cell[0] * 8, cell[1]), (0, 0, 0, 0))
    for i, (x0, x1) in enumerate(runs):
        f = clean(src[:, max(0, x0 - 4):x1 + 4])
        ys, xs = np.where(f[..., 3] > 128)
        f = f[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        img = Image.fromarray(f.astype(np.uint8), "RGBA").convert("RGBa")  # premultiplied: no dark fringes
        img = img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS).convert("RGBA")
        arr = np.array(img)
        if cid in CENTER_ON_BODY:
            cx = arr.shape[1] / 2
        else:
            top = arr[: max(1, arr.shape[0] // 3), :, 3] > 128  # head: center on it so frames don't wobble
            hx = np.where(top.any(0))[0]
            cx = (hx.min() + hx.max()) / 2
        ox = int(round(cell[0] / 2 - cx))
        oy = cell[1] - arr.shape[0]
        assert 0 <= ox and ox + arr.shape[1] <= cell[0] and oy >= 0, f"{cid} frame {i} doesn't fit the cell"
        sheet.alpha_composite(img, (i * cell[0] + ox, oy))
    out = os.path.join(ROOT, "assets/characters", cid + ".png")
    sheet.save(out)
    print(f"{cid}: {out} ({sheet.width}x{sheet.height})")


if __name__ == "__main__":
    for cid in sys.argv[1:] or ["cindy", "baby_bear"]:
        build(cid)

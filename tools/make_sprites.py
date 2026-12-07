#!/usr/bin/env python3
"""Turns a generated character sheet into the sprite sheet the game uses.

Input: assets/characters/source/<id>_source.png — one row of 8 frames on a transparent
background (idle 1, idle 2, run 1-4, jump, fall), character facing right, as made by
an image generator (the prompt is in docs/art.md).
Optional: assets/characters/source/<id>_run_source.png — 4 run frames (contact, passing,
contact with the other leg, passing) that replace frames 2-5 of the main sheet, scaled
automatically to the main sheet's run frames' height. No shadow removal there (its far
leg is a shaded gray that would be mistaken for one).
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
# Run-source frames (0-3) whose leg shading is swapped, so the shaded far leg leads in the
# second half of the cycle and the legs really alternate (the generator drew the same leg
# in front in both contact poses).
SWAP_LEGS = {"cindy": [2, 3]}


def _components(mask):
    """Labels 4-connected regions of a boolean mask: (labels, count)."""
    labels = np.zeros(mask.shape, int)
    count = 0
    h, w = mask.shape
    for y0, x0 in zip(*np.nonzero(mask)):
        if labels[y0, x0]:
            continue
        count += 1
        stack = [(y0, x0)]
        labels[y0, x0] = count
        while stack:
            y, x = stack.pop()
            for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not labels[ny, nx]:
                    labels[ny, nx] = count
                    stack.append((ny, nx))
    return labels, count


def swap_leg_shading(frame):
    """Swaps the colors of the light (near) and shaded (far) legs below the dress. Each leg
    is a region inside the outline; each is shifted as a whole, keeping its own shading."""
    rgb, a = frame[..., :3], frame[..., 3]
    blue = (rgb[..., 2] > 120) & (rgb[..., 0] < 90) & (a > 128)
    hem = np.where(blue.any(1))[0].max()
    fill = (a > 128) & (rgb.mean(-1) > 110)  # not the black outline
    fill[:hem + 1] = False
    labels, n = _components(fill)
    legs = []
    for k in range(1, n + 1):
        m = labels == k
        if m.sum() > 200:  # ignore specks
            legs.append((m, np.median(rgb[m], 0)))
    if len(legs) != 2:
        print(f"  swap_leg_shading: found {len(legs)} legs, left as is")
        return frame
    (m1, c1), (m2, c2) = legs
    out = frame.copy()
    out[m1, :3] = np.clip(rgb[m1] - c1 + c2, 0, 255)
    out[m2, :3] = np.clip(rgb[m2] - c2 + c1, 0, 255)
    return out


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


def clean(frame, shadows=True):
    """Removes the gray drop shadow under the feet (unless shadows=False) and stray specks."""
    rgb, a = frame[..., :3], frame[..., 3]
    h = frame.shape[0]
    rows = np.where((a > 128).sum(1) > 3)[0]
    bottom = rows.max()
    sat = rgb.max(-1) - rgb.min(-1)
    lum = rgb.mean(-1)
    near_bottom = np.arange(h)[:, None] > bottom - 26
    shadow = near_bottom & (sat < 30) & (lum > 60) & (lum < 160)
    frame = frame.copy()
    if shadows:
        frame[shadow] = 0
    frame[frame[..., 3] < 40] = 0
    return frame


def build(cid):
    src = np.array(Image.open(os.path.join(ROOT, "assets/characters/source", cid + "_source.png")).convert("RGBA")).astype(float)
    runs = frames_of(src)
    assert len(runs) == 8, f"{cid}: expected 8 frames, found {len(runs)}"
    scale = TEXELS_PER_UNIT / ART_PIXEL[cid]
    # (source image, x range, scale, remove shadows) per output frame
    jobs = [(src, r, scale, True) for r in runs]
    run_path = os.path.join(ROOT, "assets/characters/source", cid + "_run_source.png")
    if os.path.exists(run_path):
        run_src = np.array(Image.open(run_path).convert("RGBA")).astype(float)
        run_runs = frames_of(run_src)
        assert len(run_runs) == 4, f"{cid}: expected 4 run frames, found {len(run_runs)}"

        def height(img, r, shadows):
            f = clean(img[:, max(0, r[0] - 4):r[1] + 4], shadows)
            ys = np.where((f[..., 3] > 128).any(1))[0]
            return ys.max() - ys.min() + 1
        main_h = np.median([height(src, r, True) for r in runs[2:6]])
        run_h = np.median([height(run_src, r, False) for r in run_runs])
        run_scale = scale * main_h / run_h  # same height on screen as the main sheet's run
        for k in SWAP_LEGS.get(cid, []):
            x0, x1 = run_runs[k]
            run_src[:, x0:x1] = swap_leg_shading(run_src[:, x0:x1])
        jobs[2:6] = [(run_src, r, run_scale, False) for r in run_runs]
    cell = CELLS.get(cid, CELL)
    sheet = Image.new("RGBA", (cell[0] * 8, cell[1]), (0, 0, 0, 0))
    for i, (img_src, (x0, x1), scale, shadows) in enumerate(jobs):
        f = clean(img_src[:, max(0, x0 - 4):x1 + 4], shadows)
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

#!/usr/bin/env python3
"""Processes assets/source/thrown_carrot_source.png into assets/objects/thrown_carrot.png.

The source is the AI-generated image (carrot lying flat, tip right, leaves left,
transparent background).  We trim, scale to fit 24 × 12 game units at 4 texels
per unit (96 × 48 px), and centre it.  The game draws it centred (it spins in
flight), so the canvas is the full output size.

    python3 tools/make_thrown_carrot.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEXELS_PER_UNIT = 4
W_UNITS, H_UNITS = 24, 12
OUT_W = W_UNITS * TEXELS_PER_UNIT   # 96
OUT_H = H_UNITS * TEXELS_PER_UNIT   # 48


def main() -> None:
    src_path = os.path.join(ROOT, "assets", "source", "thrown_carrot_source.png")
    out_path = os.path.join(ROOT, "assets", "objects", "thrown_carrot.png")

    src = Image.open(src_path).convert("RGBA")
    a = np.array(src)[..., 3]
    ys, xs = np.where(a > 8)
    cropped = src.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

    # Scale to fit inside the output canvas.
    scale = min(OUT_W / cropped.width, OUT_H / cropped.height)
    new_w = round(cropped.width * scale)
    new_h = round(cropped.height * scale)
    resized = cropped.convert("RGBa").resize((new_w, new_h), Image.LANCZOS).convert("RGBA")

    out = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 0))
    ox = (OUT_W - new_w) // 2
    oy = (OUT_H - new_h) // 2
    out.alpha_composite(resized, (ox, oy))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    out.save(out_path, optimize=True)
    print(f"thrown_carrot: {out_path} ({out.width}x{out.height})")


if __name__ == "__main__":
    main()

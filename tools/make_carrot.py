#!/usr/bin/env python3
"""Processes assets/source/carrot_source.png into assets/objects/carrot.png.

The source is the AI-generated image (tip at bottom, leaves at top, transparent
background).  We trim the transparent border, scale so the carrot body fits in
16 × 32 game units at 4 texels per unit (64 × 128 px), and center it.

    python3 tools/make_carrot.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEXELS_PER_UNIT = 4
# Output size in game units.
W_UNITS, H_UNITS = 16, 32
OUT_W = W_UNITS * TEXELS_PER_UNIT   # 64
OUT_H = H_UNITS * TEXELS_PER_UNIT   # 128


def main() -> None:
    src_path = os.path.join(ROOT, "assets", "source", "carrot_source.png")
    out_path = os.path.join(ROOT, "assets", "objects", "carrot.png")

    src = Image.open(src_path).convert("RGBA")
    a = np.array(src)[..., 3]
    ys, xs = np.where(a > 8)
    cropped = src.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

    # Scale so the content fills the output height.
    scale = OUT_H / cropped.height
    new_w = round(cropped.width * scale)
    if new_w > OUT_W:
        scale = OUT_W / cropped.width
        new_w = OUT_W
    new_h = round(cropped.height * scale)
    resized = cropped.convert("RGBa").resize((new_w, new_h), Image.LANCZOS).convert("RGBA")

    out = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 0))
    ox = (OUT_W - new_w) // 2
    oy = OUT_H - new_h          # bottom-aligned
    out.alpha_composite(resized, (ox, oy))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    out.save(out_path, optimize=True)
    print(f"carrot: {out_path} ({out.width}x{out.height})")


if __name__ == "__main__":
    main()

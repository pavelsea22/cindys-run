#!/usr/bin/env python3
"""Makes the app icon (assets/icon.png, 1024 x 1024) from Cindy in the title art: her head,
ears and bow on the title screen's sky. Godot uses it as the project icon, and the web
export turns it into the browser tab icon and the iPhone / iPad Home Screen icon.

    python3 tools/make_icon.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZE = 1024
# Cindy's head, ears and bow in assets/title/heroes.png (the left figure).
CROP = (118, 0, 708, 590)
SKY_TOP = (33, 152, 253)
SKY_BOTTOM = (120, 200, 255)
# Sparkles that poke into the crop (heroes.png coordinates): erased.
# Two clusters: x 604–707 y 151–272 (large star) and x 680–707 y 287–341 (lower sliver).
ERASE = (600, 148, 708, 345)
# Leave room at the edges: iOS rounds the corners off.
MARGIN = 0.07


def main() -> None:
    heroes = Image.open(os.path.join(ROOT, "assets", "title", "heroes.png")).convert("RGBA")
    heroes.paste((0, 0, 0, 0), ERASE)
    cindy = heroes.crop(CROP)
    inner = round(SIZE * (1 - 2 * MARGIN))
    cindy = cindy.resize((inner, inner), Image.NEAREST)  # keep the pixel art crisp

    icon = Image.new("RGBA", (SIZE, SIZE))
    for y in range(SIZE):
        t = y / (SIZE - 1)
        row = tuple(round(a + (b - a) * t) for a, b in zip(SKY_TOP, SKY_BOTTOM)) + (255,)
        icon.paste(row, (0, y, SIZE, y + 1))
    # A touch lower than center: the ears take the top, the face sits in the middle.
    off = (SIZE - inner) // 2
    icon.alpha_composite(cindy, (off, off + round(SIZE * 0.03)))
    path = os.path.join(ROOT, "assets", "icon.png")
    icon.convert("RGB").save(path, optimize=True)  # opaque: iOS shows transparency as black
    print(f"assets/icon.png: {SIZE}x{SIZE}, {os.path.getsize(path) // 1024} KB")


if __name__ == "__main__":
    main()

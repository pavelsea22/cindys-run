#!/usr/bin/env python3
"""Cuts the fireball sheet (assets/characters/source/fireball_source.png, one row of 6 frames
flying right) into the strip the game uses (assets/characters/fireball.png).

Every frame gets the same cell, lined up on the round head (the right edge and a common
middle line), so only the flames move when it animates.

    python3 tools/make_fireball.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (324, 256)  # Fireball.CELL
MIDDLE = 362  # the head's middle line in the source
# Each frame's left and right edge in the source.
FRAMES = [(59, 261), (341, 605), (670, 987), (1052, 1370), (1434, 1754), (1817, 2132)]


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/characters/source/fireball_source.png")).convert("RGBA")
    # Drop the faint haze around the art.
    src.putalpha(src.getchannel("A").point(lambda a: a if a > 40 else 0))
    sheet = Image.new("RGBA", (CELL[0] * len(FRAMES), CELL[1]))
    top = MIDDLE - CELL[1] // 2
    for i, (left, right) in enumerate(FRAMES):
        frame = src.crop((left, top, right, top + CELL[1]))
        sheet.alpha_composite(frame, ((i + 1) * CELL[0] - frame.width - 2, 0))
    sheet.save(os.path.join(ROOT, "assets/characters/fireball.png"), optimize=True)


if __name__ == "__main__":
    main()

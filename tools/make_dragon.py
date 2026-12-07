#!/usr/bin/env python3
"""Cuts the dragon boss sheet (assets/characters/source/dragon_source.png) into the grid the
game uses (assets/characters/dragon.png) and the fireball (assets/characters/fireball.png).

The source is one picture with labelled rows, not a regular grid, so the frame boxes are
listed here. Output: 4 columns x 4 rows (idle, fire breath, fly, hurt), every cell the same
size. Standing frames share a baseline (feet on the cell's bottom edge) and are lined up by
the tail tip; flying frames are centered. The game draws it scaled down (Dragon.SPRITE_SCALE).

    python3 tools/make_dragon.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (260, 220)
# (left, top, right, bottom) in the source.
ROWS = {
    "idle": [(713, 82, 943, 258), (962, 83, 1190, 258), (1205, 85, 1430, 258), (1449, 72, 1669, 258)],
    "fire": [(636, 359, 888, 523), (893, 352, 1141, 524), (1144, 354, 1372, 523), (1144, 354, 1372, 523)],
    "fly": [(83, 626, 331, 837), (351, 641, 592, 813), (608, 642, 858, 830), (883, 631, 1127, 832)],
    "hurt": [(1211, 644, 1446, 828), (1460, 625, 1697, 828)],  # the second includes its stars
}
# The fireball comes from the sheet's fourth fire frame. Its flame runs into the dragon's jaws
# there, so the dragon repeats the third frame instead, and only the flame is taken from it.
FLAME = (1592, 395, 1757, 478)


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/characters/source/dragon_source.png")).convert("RGBA")
    sheet = Image.new("RGBA", (CELL[0] * 4, CELL[1] * len(ROWS)))
    for row, (name, boxes) in enumerate(ROWS.items()):
        for col, box in enumerate(boxes):
            frame = src.crop(box)
            frame = frame.crop(frame.getbbox())
            x = (CELL[0] - frame.width) // 2 if name == "fly" else 4
            sheet.alpha_composite(frame, (col * CELL[0] + x, (row + 1) * CELL[1] - frame.height))
    sheet.save(os.path.join(ROOT, "assets/characters/dragon.png"), optimize=True)
    flame = src.crop(FLAME)
    # Keep the orange and yellow; drop bits of red jaw and dark outline.
    flame.putdata([p if p[1] > 90 else (0, 0, 0, 0) for p in flame.getdata()])
    flame.crop(flame.getbbox()).save(os.path.join(ROOT, "assets/characters/fireball.png"), optimize=True)


if __name__ == "__main__":
    main()

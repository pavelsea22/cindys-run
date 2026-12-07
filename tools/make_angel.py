#!/usr/bin/env python3
"""Cuts Cindy's dying sheet (assets/characters/source/cindy_angel_source.png) into the grid the
game uses (assets/characters/cindy_angel.png): 8 columns x 2 rows, collapsing above, the
angel below.

Collapse frames keep a common floor line and are centered; angel frames are lined up by the
halo, keeping the height they were drawn at (so the drawn bobbing stays).

    python3 tools/make_angel.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (300, 340)  # Ascension.CELL
FLOOR = 345  # the collapse row's floor line in the source
PAD = 12  # empty rows under it, so the rows don't bleed into each other when scaled down (Ascension.PAD)
ANGEL_TOP = 368
# Each frame's left and right edge in the source.
COLLAPSE = [(40, 218), (299, 524), (577, 771), (848, 1047), (1099, 1315), (1351, 1589), (1627, 1863), (1899, 2153)]
ANGEL = [(17, 257), (296, 523), (570, 783), (833, 1058), (1097, 1324), (1364, 1592), (1634, 1878), (1915, 2153)]


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/characters/source/cindy_angel_source.png")).convert("RGBA")
    # Drop the faint haze around the art.
    src.putalpha(src.getchannel("A").point(lambda a: a if a > 40 else 0))
    sheet = Image.new("RGBA", (CELL[0] * 8, CELL[1] * 2))
    for i, (left, right) in enumerate(COLLAPSE):
        frame = src.crop((left, FLOOR + PAD - CELL[1], right, FLOOR + PAD))
        sheet.alpha_composite(frame, (i * CELL[0] + (CELL[0] - frame.width) // 2, 0))
    for i, (left, right) in enumerate(ANGEL):
        frame = src.crop((left, ANGEL_TOP, right, ANGEL_TOP + CELL[1]))
        # The halo is the only thing in the top rows of a frame: center on it.
        top = frame.getbbox()[1]
        halo = frame.crop((0, top, frame.width, top + 18)).getbbox()
        x = CELL[0] // 2 - (halo[0] + halo[2]) // 2
        sheet.alpha_composite(frame, (i * CELL[0] + x, CELL[1]))
    sheet.save(os.path.join(ROOT, "assets/characters/cindy_angel.png"), optimize=True)


if __name__ == "__main__":
    main()

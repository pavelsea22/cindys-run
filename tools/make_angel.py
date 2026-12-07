#!/usr/bin/env python3
"""Cuts a character's dying sheet (assets/characters/source/<id>_angel_source.png) into the
grid the game uses (assets/characters/<id>_angel.png): 8 columns x 2 rows, collapsing above,
the angel below.

Collapse frames keep a common floor line and are centered; angel frames are lined up by the
halo, keeping the height they were drawn at (so the drawn bobbing stays).

    python3 tools/make_angel.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (300, 340)  # Ascension.CELL
PAD = 12  # empty rows under the floor line, so the rows don't bleed into each other (Ascension.PAD)
# Per character, in the source: the collapse row's floor line, where the angel row's cells
# start, and each frame's left and right edge.
SHEETS = {
    "cindy": {
        "floor": 345,
        "angel_top": 368,
        "collapse": [(40, 218), (299, 524), (577, 771), (848, 1047), (1099, 1315), (1351, 1589), (1627, 1863), (1899, 2153)],
        "angel": [(17, 257), (296, 523), (570, 783), (833, 1058), (1097, 1324), (1364, 1592), (1634, 1878), (1915, 2153)],
    },
    "baby_bear": {
        "floor": 333,
        "angel_top": 359,
        "collapse": [(42, 227), (310, 546), (546, 761), (819, 1037), (1077, 1301), (1333, 1589), (1607, 1871), (1901, 2152)],
        "angel": [(9, 249), (284, 515), (554, 781), (821, 1046), (1086, 1315), (1352, 1598), (1617, 1871), (1905, 2148)],
    },
}


def main() -> None:
    for name, boxes in SHEETS.items():
        make(name, boxes)


def make(name: str, boxes: dict) -> None:
    src = Image.open(os.path.join(ROOT, f"assets/characters/source/{name}_angel_source.png")).convert("RGBA")
    # Drop the faint haze around the art.
    src.putalpha(src.getchannel("A").point(lambda a: a if a > 40 else 0))
    sheet = Image.new("RGBA", (CELL[0] * 8, CELL[1] * 2))
    bottom = boxes["floor"] + PAD
    for i, (left, right) in enumerate(boxes["collapse"]):
        frame = src.crop((left, bottom - CELL[1], right, bottom))
        sheet.alpha_composite(frame, (i * CELL[0] + (CELL[0] - frame.width) // 2, 0))
    for i, (left, right) in enumerate(boxes["angel"]):
        frame = src.crop((left, boxes["angel_top"], right, boxes["angel_top"] + CELL[1]))
        # The halo is the only thing in the top rows of a frame: center on it.
        top = frame.getbbox()[1]
        halo = frame.crop((0, top, frame.width, top + 18)).getbbox()
        x = CELL[0] // 2 - (halo[0] + halo[2]) // 2
        sheet.alpha_composite(frame, (i * CELL[0] + x, CELL[1]))
    sheet.save(os.path.join(ROOT, f"assets/characters/{name}_angel.png"), optimize=True)


if __name__ == "__main__":
    main()

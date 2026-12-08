#!/usr/bin/env python3
"""Cuts the monkey sheet (assets/characters/source/monkey_source.png) into what the game uses:
  - assets/characters/monkey.png: 7 columns x 2 rows (idle, throw), branch included
  - assets/characters/coconut.png: one coconut
  - assets/characters/coconut_splat.png: 4 impact frames in a row

The source has row labels and is not a regular grid, so the frame boxes are listed here. Monkey
frames are lined up by the left leaves of the branch, which sit on the cell's bottom edge. One
throw frame is skipped: its falling coconut overlaps the branch.

    python3 tools/make_monkey.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (260, 250)
SPLASH_CELL = (140, 110)
COLUMNS = 7
# (left, top, right, bottom) in the source.
ROWS = {
    "idle": [(246, 16, 505, 208), (536, 16, 795, 208), (826, 16, 1086, 208)],
    "throw": [(182, 255, 420, 450), (426, 255, 662, 450), (674, 245, 906, 450), (912, 208, 1142, 450),
              (1154, 250, 1394, 450), (1662, 250, 1908, 450), (1912, 250, 2154, 450)],
}
BALL = (289, 595, 363, 665)
SPLASH = [(1098, 590, 1236, 690), (1250, 590, 1392, 690), (1404, 570, 1542, 690), (1552, 595, 1694, 690)]


def trimmed(src: Image.Image, box: tuple) -> Image.Image:
    frame = src.crop(box)
    solid = frame.getchannel("A").point(lambda a: 255 if a > 20 else 0)
    return frame.crop(solid.getbbox())


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/characters/source/monkey_source.png")).convert("RGBA")
    sheet = Image.new("RGBA", (CELL[0] * COLUMNS, CELL[1] * len(ROWS)))
    for row, boxes in enumerate(ROWS.values()):
        for col, box in enumerate(boxes):
            frame = trimmed(src, box)
            assert frame.width <= CELL[0] - 4 and frame.height <= CELL[1], (row, col, frame.size)
            sheet.alpha_composite(frame, (col * CELL[0] + 4, (row + 1) * CELL[1] - frame.height))
    sheet.save(os.path.join(ROOT, "assets/characters/monkey.png"), optimize=True)

    trimmed(src, BALL).save(os.path.join(ROOT, "assets/characters/coconut.png"), optimize=True)

    splash = Image.new("RGBA", (SPLASH_CELL[0] * len(SPLASH), SPLASH_CELL[1]))
    for i, box in enumerate(SPLASH):
        frame = trimmed(src, box)
        splash.alpha_composite(frame, (i * SPLASH_CELL[0] + (SPLASH_CELL[0] - frame.width) // 2,
                                       SPLASH_CELL[1] - frame.height))
    splash.save(os.path.join(ROOT, "assets/characters/coconut_splat.png"), optimize=True)


if __name__ == "__main__":
    main()

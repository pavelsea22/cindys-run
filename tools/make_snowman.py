#!/usr/bin/env python3
"""Cuts the Evil Snowman sheet (assets/characters/source/snowman_source.png) into what the
game uses:
  - assets/characters/snowman.png: 6 columns x 4 rows (idle, throw, hit, melt)
  - assets/characters/snowball.png: one ball
  - assets/characters/snow_splash.png: 5 frames in a row

The source is not a regular grid, so the frame boxes are listed here. Boss frames are lined up
by the middle of the snow at their feet, which sits on the cell's bottom edge. The snowballs
drawn in flight next to two of the throw frames are erased (the game throws its own).

    python3 tools/make_snowman.py
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (250, 215)
SPLASH_CELL = (180, 110)
COLUMNS = 6
# (left, top, right, bottom) in the source.
ROWS = {
    "idle": [(545, 12, 742, 216), (788, 12, 988, 216), (1040, 12, 1236, 216), (1284, 12, 1484, 216)],
    "throw": [(462, 250, 658, 464), (678, 250, 872, 464), (878, 250, 1086, 464),
              (1108, 250, 1298, 464), (1336, 250, 1519, 464), (1556, 250, 1758, 464)],
    "hit": [(18, 512, 230, 724), (240, 512, 441, 724), (462, 512, 655, 724)],
    "melt": [(656, 515, 852, 724), (1065, 545, 1273, 724), (1290, 575, 1517, 724), (1536, 625, 1758, 724)],
}
IN_FLIGHT = [(1320, 308, 1365, 350), (1500, 285, 1576, 327)]
BALL = (666, 772, 742, 848)
SPLASH = [(838, 755, 925, 858), (975, 755, 1100, 858), (1145, 755, 1320, 858),
          (1360, 755, 1512, 858), (1545, 755, 1672, 858)]


def trimmed(src: Image.Image, box: tuple) -> Image.Image:
    frame = src.crop(box)
    solid = frame.getchannel("A").point(lambda a: 255 if a > 20 else 0)
    return frame.crop(solid.getbbox())


def feet_middle(frame: Image.Image) -> int:
    box = frame.crop((0, frame.height - 14, frame.width, frame.height)).getbbox()
    return (box[0] + box[2]) // 2


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/characters/source/snowman_source.png")).convert("RGBA")
    clean = src.copy()
    for box in IN_FLIGHT:
        ImageDraw.Draw(clean).rectangle(box, fill=(0, 0, 0, 0))
    sheet = Image.new("RGBA", (CELL[0] * COLUMNS, CELL[1] * len(ROWS)))
    for row, boxes in enumerate(ROWS.values()):
        for col, box in enumerate(boxes):
            frame = trimmed(clean, box)
            x = CELL[0] // 2 - feet_middle(frame)
            assert 0 <= x and x + frame.width <= CELL[0], (row, col, x, frame.width)
            sheet.alpha_composite(frame, (col * CELL[0] + x, (row + 1) * CELL[1] - frame.height))
    sheet.save(os.path.join(ROOT, "assets/characters/snowman.png"), optimize=True)

    src.crop(BALL).save(os.path.join(ROOT, "assets/characters/snowball.png"), optimize=True)

    splash = Image.new("RGBA", (SPLASH_CELL[0] * len(SPLASH), SPLASH_CELL[1]))
    for i, box in enumerate(SPLASH):
        frame = trimmed(src, box)
        splash.alpha_composite(frame, (i * SPLASH_CELL[0] + (SPLASH_CELL[0] - frame.width) // 2,
                                       SPLASH_CELL[1] - frame.height))
    splash.save(os.path.join(ROOT, "assets/characters/snow_splash.png"), optimize=True)


if __name__ == "__main__":
    main()

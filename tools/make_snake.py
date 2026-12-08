#!/usr/bin/env python3
"""Cuts the snake sheet (assets/characters/source/snake_source.png) into the grid the game uses
(assets/characters/snake.png): 7 columns x 3 rows (idle, attack, stunned).

The source has row labels and is not a regular grid, so the frame boxes are listed here. Frames
are lined up by the left edge of the coil, which sits on the cell's bottom edge.

    python3 tools/make_snake.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (350, 200)
COLUMNS = 7
## Where the middle of the coil is in a cell.
COIL_X = 105
# (left, top, right, bottom) in the source.
ROWS = {
    "idle": [(68, 45, 280, 215), (350, 45, 560, 215), (632, 45, 840, 215), (912, 45, 1120, 215)],
    "attack": [(68, 295, 278, 462), (350, 295, 570, 462), (634, 290, 868, 462), (912, 275, 1190, 462),
               (1212, 262, 1555, 462), (1570, 285, 1840, 462), (1910, 295, 2125, 465)],
    "stunned": [(65, 545, 282, 700), (350, 526, 560, 700), (632, 515, 845, 700), (920, 520, 1128, 700)],
}


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/characters/source/snake_source.png")).convert("RGBA")
    sheet = Image.new("RGBA", (CELL[0] * COLUMNS, CELL[1] * len(ROWS)))
    for row, boxes in enumerate(ROWS.values()):
        for col, box in enumerate(boxes):
            frame = src.crop(box)
            frame = frame.crop(frame.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox())
            # The coil's base: whatever is on the floor.
            left = frame.crop((0, frame.height - 30, frame.width, frame.height)).getbbox()[0]
            x = COIL_X - 95 - left
            sheet.alpha_composite(frame, (col * CELL[0] + x, (row + 1) * CELL[1] - frame.height))
    sheet.save(os.path.join(ROOT, "assets/characters/snake.png"), optimize=True)


if __name__ == "__main__":
    main()

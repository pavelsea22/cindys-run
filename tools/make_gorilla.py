#!/usr/bin/env python3
"""Cuts the gorilla boss sheet (assets/characters/source/gorilla_source.png) into the grid the
game uses (assets/characters/gorilla.png): 12 columns x 4 rows (idle, roar, chest beat, throw).

The source has row labels and is not a regular grid, so the frame boxes are listed here. Frames
are lined up by the middle of his feet and hands on the floor. The sheet's coconuts are not cut:
the game uses the monkeys' coconut.

    python3 tools/make_gorilla.py
"""
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (230, 172)
COLUMNS = 12
# (left, top, right, bottom) in the source.
ROWS = {
    "idle": [(162, 19, 327, 163), (353, 18, 513, 163), (537, 19, 696, 163), (723, 19, 884, 163)],
    "roar": [(1101, 24, 1263, 163), (1288, 25, 1445, 161), (1461, 14, 1625, 162), (1643, 14, 1808, 162),
             (1826, 25, 1986, 162), (2006, 27, 2165, 162)],
    "beat": [(201, 191, 371, 336), (401, 189, 572, 336), (594, 189, 770, 336), (789, 191, 961, 336),
             (977, 189, 1149, 336), (1166, 190, 1339, 336), (1360, 190, 1536, 336), (1560, 189, 1737, 336),
             (1765, 191, 1936, 337)],
    "throw": [(192, 390, 346, 542), (360, 390, 506, 544), (525, 386, 663, 537), (679, 377, 823, 537),
              (833, 373, 983, 539), (1001, 373, 1161, 540), (1172, 373, 1314, 540), (1315, 385, 1497, 540),
              (1483, 389, 1644, 540), (1659, 418, 1803, 542), (1822, 388, 1979, 542), (1994, 390, 2143, 542)],
}
# Throw frames whose boxes overlap a neighbour (or a swoosh): keep only the gorilla himself.
CROWDED = {("throw", 7), ("throw", 8), ("throw", 9)}


def body_only(frame: Image.Image) -> Image.Image:
    """Everything connected to the pixel low in the middle: the gorilla, not what's around him."""
    mask = frame.getchannel("A").point(lambda a: 255 if a > 20 else 0)
    x = frame.width // 2
    y = next(y for y in range(frame.height * 2 // 3, 0, -1) if mask.getpixel((x, y)) == 255)
    ImageDraw.floodfill(mask, (x, y), 128)
    keep = mask.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MaxFilter(3))
    out = Image.new("RGBA", frame.size)
    out.paste(frame, (0, 0), keep)
    return out


def feet_middle(frame: Image.Image) -> int:
    box = frame.crop((0, frame.height - 14, frame.width, frame.height)).getbbox()
    return (box[0] + box[2]) // 2


def main() -> None:
    src = Image.open(os.path.join(ROOT, "assets/characters/source/gorilla_source.png")).convert("RGBA")
    sheet = Image.new("RGBA", (CELL[0] * COLUMNS, CELL[1] * len(ROWS)))
    for row, (name, boxes) in enumerate(ROWS.items()):
        for col, box in enumerate(boxes):
            frame = src.crop(box)
            if (name, col) in CROWDED:
                frame = body_only(frame)
            frame = frame.crop(frame.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox())
            x = CELL[0] // 2 - feet_middle(frame)
            assert 0 <= x and x + frame.width <= CELL[0], (row, col, x, frame.width)
            sheet.alpha_composite(frame, (col * CELL[0] + x, (row + 1) * CELL[1] - frame.height))
    sheet.save(os.path.join(ROOT, "assets/characters/gorilla.png"), optimize=True)


if __name__ == "__main__":
    main()

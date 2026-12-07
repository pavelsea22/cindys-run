#!/usr/bin/env python3
"""Draws the grand door behind the dragon (assets/objects/grand_door.png): a stone arch with
gold trim, a gem, and two wooden doors that swing open onto warm light.

Pixel art, FRAMES frames side by side from closed to open, each CELL art pixels; the game
draws it at twice that size.

    python3 tools/make_door.py
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = (72, 92)  # GrandDoor art size (LevelExit.GRAND_CELL)
FRAMES = 5

INK = (58, 36, 52, 255)
STONE = (226, 214, 232, 255)
STONE_SHADE = (176, 160, 196, 255)
STONE_LIGHT = (250, 244, 252, 255)
GOLD = (255, 204, 64, 255)
GOLD_SHADE = (206, 142, 30, 255)
GOLD_LIGHT = (255, 240, 160, 255)
WOOD = (150, 78, 56, 255)
WOOD_SHADE = (112, 54, 44, 255)
WOOD_LIGHT = (180, 100, 68, 255)
LIGHT = [(255, 170, 80, 255), (255, 202, 100, 255), (255, 228, 140, 255), (255, 246, 190, 255), (255, 255, 236, 255)]
GEM = (80, 200, 235, 255)
GEM_LIGHT = (200, 248, 255, 255)

CX = CELL[0] // 2
SPRING = 38  # where the arch starts, from the top
FLOOR = CELL[1]
OUTER = 33  # half width of the stonework
INNER = 22  # half width of the doorway


def arch(draw: ImageDraw.ImageDraw, half: int, fill, bottom: int = FLOOR) -> None:
    draw.pieslice((CX - half, SPRING - half, CX + half - 1, SPRING + half - 1), 180, 360, fill=fill)
    draw.rectangle((CX - half, SPRING, CX + half - 1, bottom - 1), fill=fill)


def doorway_mask() -> Image.Image:
    mask = Image.new("L", CELL)
    arch(ImageDraw.Draw(mask), INNER, 255, FLOOR - 4)
    return mask


def inside(openness: float) -> Image.Image:
    """What is in the doorway: light, with the two wooden leaves covering part of it."""
    art = Image.new("RGBA", CELL)
    d = ImageDraw.Draw(art)
    d.rectangle((0, 0, CELL[0], CELL[1]), fill=LIGHT[0])
    for i, color in enumerate(LIGHT[1:]):
        rx, ry = 22 - i * 5, 44 - i * 9
        d.ellipse((CX - rx, 58 - ry, CX + rx - 1, 58 + ry), fill=color)
    leaf = round(INNER * (1.0 - 0.8 * openness))
    for side in (-1, 1):
        edge = CX + side * INNER  # the hinge
        x0, x1 = sorted((edge, edge - side * leaf))
        d.rectangle((x0, 0, x1 - 1, FLOOR), fill=WOOD)
        for x in range(x0 + 3, x1 - 1, 5):  # planks
            d.line((x, 0, x, FLOOR), fill=WOOD_SHADE)
            d.line((x + 1, 0, x + 1, FLOOR), fill=WOOD_LIGHT)
        for y in (34, 74):  # gold bands
            d.rectangle((x0, y, x1 - 1, y + 3), fill=GOLD)
            d.line((x0, y + 3, x1 - 1, y + 3), fill=GOLD_SHADE)
            for x in range(x0 + 2, x1 - 1, 5):
                d.point((x, y + 1), fill=GOLD_LIGHT)
        free = edge - side * leaf
        d.line((free - (side < 0), 0, free - (side < 0), FLOOR), fill=INK)
        if leaf >= 10:  # ring handle
            hx = free + side * 5
            d.ellipse((hx - 3, 55, hx + 2, 61), outline=GOLD_LIGHT)
            d.point((hx, 61), fill=GOLD_SHADE)
    return art


def frame(openness: float) -> Image.Image:
    art = Image.new("RGBA", CELL)
    d = ImageDraw.Draw(art)
    # Stonework: ink outline, then stone.
    arch(d, OUTER + 1, INK)
    arch(d, OUTER, STONE)
    for deg in range(180, 361, 20):  # the arch's blocks
        a = math.radians(deg)
        d.line((CX + math.cos(a) * INNER, SPRING + math.sin(a) * INNER,
                CX + math.cos(a) * OUTER, SPRING + math.sin(a) * OUTER), fill=STONE_SHADE)
    for y in range(SPRING + 10, FLOOR - 8, 11):  # the pillars' blocks
        for side in (-1, 1):
            x0, x1 = sorted((CX + side * INNER, CX + side * OUTER))
            d.line((x0, y, x1 - 1, y), fill=STONE_SHADE)
    d.line((CX - OUTER, SPRING, CX - OUTER, FLOOR), fill=STONE_LIGHT)
    d.arc((CX - OUTER, SPRING - OUTER, CX + OUTER - 1, SPRING + OUTER - 1), 180, 300, fill=STONE_LIGHT)
    d.line((CX + OUTER - 2, SPRING, CX + OUTER - 2, FLOOR), fill=STONE_SHADE, width=2)
    # Gold trim around the doorway.
    arch(d, INNER + 4, INK)
    arch(d, INNER + 3, GOLD)
    arch(d, INNER + 1, GOLD_SHADE)
    arch(d, INNER, INK)
    art.paste(inside(openness), (0, 0), doorway_mask())
    # Gold capitals and bases on the pillars.
    for side in (-1, 1):
        x0, x1 = sorted((CX + side * (INNER + 1), CX + side * (OUTER + 2)))
        for y in (SPRING - 2, FLOOR - 10):
            d.rectangle((x0, y, x1, y + 5), fill=GOLD, outline=INK)
            d.line((x0 + 1, y + 1, x1 - 1, y + 1), fill=GOLD_LIGHT)
    # Two steps.
    d.rectangle((CX - INNER - 4, FLOOR - 5, CX + INNER + 3, FLOOR - 1), fill=STONE_SHADE, outline=INK)
    d.line((CX - INNER - 3, FLOOR - 4, CX + INNER + 2, FLOOR - 4), fill=STONE_LIGHT)
    # The gem on top, in a gold setting.
    top = SPRING - OUTER
    d.polygon([(CX, top - 5), (CX + 9, top + 5), (CX, top + 15), (CX - 9, top + 5)], fill=GOLD, outline=INK)
    d.polygon([(CX, top - 1), (CX + 5, top + 5), (CX, top + 11), (CX - 5, top + 5)], fill=GEM, outline=GOLD_SHADE)
    d.line((CX - 2, top + 3, CX, top + 1), fill=GEM_LIGHT)
    return art


def main() -> None:
    sheet = Image.new("RGBA", (CELL[0] * FRAMES, CELL[1]))
    for i in range(FRAMES):
        sheet.paste(frame(i / (FRAMES - 1)), (i * CELL[0], 0))
    sheet.save(os.path.join(ROOT, "assets/objects/grand_door.png"), optimize=True)


if __name__ == "__main__":
    main()

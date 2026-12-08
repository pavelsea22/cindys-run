# Art style guide

Read this before generating any art. It describes the sprites that are in the game now. Where it differs from the older prompt in `docs/art.md` (24x24 frames, Kenney palette), follow this file.

**The reference images matter more than these words.** Attach them to every generation.

## Look

- Cute, friendly 2D platformer art for a 7-year-old. Nothing gory or frightening: bosses are grumpy, not scary.
- Pixel-art look with visible stair-stepped edges. It does not need a strict pixel grid.
- Flat color, one shadow tone, small highlights.
- Thick, very dark outline (near-black with a purple or brown tint) around every character and object.
- No text, labels, frame numbers, ground line or drop shadow.
- Transparent background.

Two levels of detail are in use. Match the family the new asset belongs to:

| Family | Examples | Detail | Reference |
| --- | --- | --- | --- |
| Heroes and friends | Cindy, Baby Bear, Piggy | Simple shapes, big flat areas, thickest outline | `assets/characters/source/cindy_source.png` |
| Enemies and scenery | monkey, snake, gorilla, jungle, meadow | More shading and texture | `assets/characters/source/snake_source.png`, `assets/source/meadow_platforms_source.png` |

Items the heroes use (carrot, honey pot) follow the heroes.

## Characters

Colors are approximate, sampled from the source sheets.

- **Cindy:** cream-white bunny (`#fbeddd`, shadow `#f1dcc9`), long upright ears with pink insides, small dark eyes, pink nose, blue dress with an embroidered stripe down the front, pink scarf, gold bell. Outline `#100918`.
- **Baby Bear:** warm tan bear (`#dc9d7e`, muzzle `#f9e4ce`), round ears, blue overalls, red scarf, yellow backpack. Outline `#1a161e`.
- **Piggy:** pink pig (`#ebb4b3`, shadow `#b76b6a`), on four legs, curly tail. Outline `#281f20`.

Never redesign a character unless the queue item says so: same proportions, colors and clothes in every frame.

## Sheets

- Frames of equal size in one horizontal row, well separated, with clear empty space between them.
- Same scale and same baseline in every frame.
- Heroes face right. Piggy faces left.
- Hero movement sheet, 8 frames: idle 1, idle 2, run 1, run 2, run 3, run 4, jump, fall.
- Run cycles must alternate legs, with the far leg shaded. Check this: the generator tends to keep the same leg in front.
- Existing character sheets are about 2172x724.

## Prompt template

```
Match the attached reference images exactly in style: outline, shading, level of detail and colors.
Subject: <what it is>
Layout: <single object | one row of N frames: list them>, facing <direction>.
Cute and friendly, for a young child. Transparent background.
No text, labels, shadows or ground. Keep clear space between frames.
```

# Art style guide

Read this before generating any art. Use the SNES-era pixel style below. It supersedes the older prompt in `docs/art.md` (24x24 frames, Kenney palette) and the previous, softer rendering style.

## References

- Use `art/snes/cindy_example.png` as the rendering-style reference.
- When preserving a character, also attach its existing source image as a design reference. Use it for proportions, face, clothes, colors and identity; use the SNES example for pixel treatment.
- If references disagree about rendering, the SNES example wins. Do not copy its pose unless the queue item asks for it.

## Look

- Cute, friendly 2D platformer art for a 7-year-old. Nothing gory or frightening: bosses are grumpy, not scary.
- Crisp 16-bit SNES-inspired pixel art with deliberate, consistent pixel clusters and visible stair-stepped edges. Keep the pixel scale coherent within each asset; do not use soft painted edges.
- Use a rich but controlled palette. Shade each material with a small color ramp, usually a base, shadow and selective highlight. Light comes from the top left.
- Use clean, thick, very dark outlines (near-black with a purple or brown tint) around characters and foreground objects.
- No gradients, blur, anti-aliasing, painterly texture or 3D rendering.
- No text, labels, frame numbers, ground line or drop shadow. Transparent background for isolated sprites.

Both detail families use the same SNES pixel language:

| Family | Examples | Detail | Reference |
| --- | --- | --- | --- |
| Heroes and friends | Cindy, Baby Bear, Piggy | Simple shapes, broad color areas, few shading ramps, thickest outline | `art/snes/cindy_example.png` for rendering; the matching `assets/characters/source/*_source.png` for design |
| Enemies and scenery | monkey, snake, gorilla, jungle, meadow | More clusters and material detail, with the same pixel scale, palette discipline and outline treatment | `art/snes/cindy_example.png` for rendering; the matching existing source image for design |

Items the heroes use (carrot, honey pot) follow the heroes' simpler detail level.

## Characters

Colors are approximate and should stay recognizable; tune their shading into the limited ramps above.

- **Cindy:** cream-white bunny (`#fbeddd`, shadow `#f1dcc9`), long upright ears with pink insides, small dark eyes, pink nose, blue dress with an embroidered stripe down the front, pink scarf, gold bell. Outline `#100918`.
- **Baby Bear:** warm tan bear (`#dc9d7e`, muzzle `#f9e4ce`), round ears, blue overalls, red scarf, yellow backpack. Outline `#1a161e`.
- **Piggy:** pink pig (`#ebb4b3`, shadow `#b76b6a`), on four legs, curly tail. Outline `#281f20`.

Never redesign a character unless the queue item says so: keep the same proportions, colors, clothes and identifying features in every frame.

## Sheets

- Frames of equal size in one horizontal row, well separated, with clear empty space between them.
- Same scale and baseline in every frame. Heroes face right. Piggy faces left.
- Hero movement sheet, 8 frames: idle 1, idle 2, run 1, run 2, run 3, run 4, jump, fall.
- Run cycles must alternate legs, with the far leg shaded. Check this: generators often keep the same leg in front.
- For Cindy, the pipeline can use `assets/characters/source/cindy_run_source.png` as a separate 4-frame run cycle, replacing the run frames in the 8-frame source. Keep both sheets in the same SNES style.
- Generated source sheets are high-resolution references for `tools/make_sprites.py`; do not force the source into 24x24 pixels. The processor downsamples them to the game sheet.

## Prompt template

```text
Create crisp 16-bit SNES-era pixel art for Cindy's Run, a cute side-view platformer for a young child.
Style reference: art/snes/cindy_example.png. Match its deliberate pixel clusters, controlled color ramps, dark outline and top-left lighting.
Character design reference: <matching existing character source image; preserve identity, proportions, colors and costume>.
Subject: <what it is>
Layout: <single object | one row of N frames: list them>, facing <direction>.
Use a consistent pixel scale, bold readable silhouettes and a rich but controlled palette. No gradients, blur, anti-aliasing, painterly texture, 3D rendering, text, labels, ground or drop shadow. Transparent background. Keep clear space between frames.
```

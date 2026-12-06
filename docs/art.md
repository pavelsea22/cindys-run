# Character art

Cindy and Baby Bear were drawn by ChatGPT's image generator (Dec 5) from the prompt below, then turned into game sprite sheets by `tools/make_sprites.py`.

## The prompt

```
Create a pixel-art sprite sheet for a 2D platformer character.

Character: Cindy, a small, cute white bunny with long upright ears (inner ears pink), a round body, big dark eyes, a tiny pink nose and a small fluffy tail. Friendly and readable for a 7-year-old player.

Style: match Kenney's "Pixel Platformer" asset pack — chunky, clean pixel art, a limited palette of about 12 colors, a dark 1-pixel outline (dark slate, not pure black), flat shading with one highlight and one shadow tone, no anti-aliasing, no gradients, no blur, no text.

Format:
- Each frame is exactly 24×24 pixels, drawn on a strict pixel grid, then shown enlarged ×16 (each art pixel = a 16×16 block of one solid color).
- One horizontal row of 8 frames, all equal size, character facing RIGHT, feet on the same baseline in every frame, centered in the frame, with no overlap between frames.
- Frames, left to right: idle 1, idle 2 (slight breathing/ear bob), run 1, run 2, run 3, run 4, jump (rising, ears back), fall (ears up, arms out).
- Transparent background (if not possible, a flat solid magenta #FF00FF background).
- The same character design, size and colors in every frame.
```

For another character, change the "Character:" line, attach an existing sheet and ask for "same style, same size, same baseline, same frame layout".

## Splash screen

`assets/title_art.png` is the title art, made with ChatGPT. Godot shows it while starting (and the web build while downloading), in Keep mode on its sky blue so the title is never cropped, and the browser build's "Tap to play" screen shows it again. The original is in `assets/source/title_art_source.png`; the game copy is reduced to 256 colors with dithering (1.7 MB → 0.4 MB, no visible difference) so the web build starts faster. To replace it, save the new image as the source and run:

```
python3 -c "from PIL import Image; Image.open('assets/source/title_art_source.png').convert('RGB').quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save('assets/title_art.png', optimize=True)"
```

If its sky color changes, update `boot_splash/bg_color` in `project.godot` and `SKY` in `game/ui/start_screen.gd`.

## Adding or replacing a character's art

1. Save the generated image as `assets/characters/source/<id>_source.png` (transparent background, 8 frames in one row).
2. Add the id's art-pixel size (source pixels per art pixel, about 10–11) to `ART_PIXEL` in `tools/make_sprites.py`, and run `python3 tools/make_sprites.py <id>`. It removes drop shadows, puts the feet on the bottom edge, centers each frame on the head and writes `assets/characters/<id>.png`.
3. Point the character's `sprite_sheet` at it in `game/player/character_def.gd`. New sheets need mipmaps on in their import settings (Import dock, or `mipmaps/generate=true` in the `.import` file).

The generator's pixels are not on a true grid, so the sheet keeps 4 texels per game unit and `CharacterLook` scales it down smoothly instead of snapping to one texel per art pixel (that mangled the eyes). Sprites are drawn 1.25× the hitbox, about 1.3 tiles tall like Kenney's characters; collision is unchanged.

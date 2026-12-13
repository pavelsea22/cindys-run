# Character art

## The graphics pipeline

Claude Code (running on the Mac) asks OpenAI's Codex CLI to draw, then puts the result into the game, with no files carried between apps by hand.

| File | What it holds |
| --- | --- |
| `art/queue.md` | What to draw, one item per asset with a status, and the rules the agent follows |
| `art/STYLE.md` | The look, character descriptions, sheet layouts and a prompt template |

**Setup, once:** `brew install --cask codex`, then `codex login` with "Sign in with ChatGPT". Images count against the ChatGPT plan's limits; no API key is used. Claude Code's allowed commands (`.claude/settings.local.json`) include `codex exec`, so it doesn't stop to ask.

**To run it:** add items to `art/queue.md`, switch to the `art` branch, start Claude Code and say "Work through art/queue.md."

**What happens for each `todo` item:**

1. Claude writes the prompt and runs `codex exec`, attaching existing sprites as references.
2. The original is saved as the item's source file.
3. Claude checks it (transparency, frames, size, match with the references, how it looks in the game), with at most 3 attempts. If it still fails, the old art stays and the item is marked `failed` or `blocked`.
4. A script in `tools/` cuts it into the game file, and the code is pointed at it. Looks only: hitboxes, tuning, levels and replays don't change.
5. Claude runs the tests and commits that asset on its own.

At the end it exports a web build, adds a DEVLOG entry and lists what changed. It does not merge into `main`.

**Review:** play the game on the `art` branch (⌘B in Godot), then merge what you like. The agent's own visual check is not reliable enough to skip this: on the first run it passed an app icon with clipped sparkles on one edge.

The sections below describe the individual assets. For style and prompts, `art/STYLE.md` replaces the older prompt below.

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

## Title art (splash and start screen)

Made with ChatGPT as three layers, so it can fill any window shape: a wide scenery background with no text or characters (plain sky along the top, plain dirt along the bottom), Cindy and Baby Bear on a transparent background, and the "Cindy's Run" banner on a transparent background. The originals are in `assets/source/title_*_source.png`.

`python3 tools/make_title_art.py` trims the two transparent layers, reduces all three to 256 colors (about a quarter of the size, no visible difference) into `assets/title/`, and composes `assets/splash.png` from them at 1920 x 1080.

- **Start-up splash** (desktop, and the web build's loading screen): `assets/splash.png` in Cover mode, so it fills the window and crops a little at the edges on other shapes. The web build's page is told to do the same with a small CSS rule in the export preset's `head_include`.
- **"Tap to play" screen** (web build): `StartScreen` lays out the three layers itself. The scenery fills the width and sits on the bottom edge, with the sky color continued above it on tall screens; the characters stand on its grass, the banner sits above them, and the prompt sits on the dirt.

The layout numbers (where the grass is, how big the characters and banner are) are in both `start_screen.gd` and `make_title_art.py`; change them together. If a new background's grass line or sky color changes, update `GRASS_TOP`, `DIRT_MIDDLE` and `SKY` there, and `boot_splash/bg_color` in `project.godot`.

## Adding or replacing a character's art

1. Save the generated image as `assets/characters/source/<id>_source.png` (transparent background, 8 frames in one row).
2. Add the id's art-pixel size (source pixels per art pixel, about 10–11) to `ART_PIXEL` in `tools/make_sprites.py`, and run `python3 tools/make_sprites.py <id>`. It removes drop shadows, puts the feet on the bottom edge, centers each frame on the head and writes `assets/characters/<id>.png`.
3. Point the character's `sprite_sheet` at it in `game/player/character_def.gd`. New sheets need mipmaps on in their import settings (Import dock, or `mipmaps/generate=true` in the `.import` file).

The generator's pixels are not on a true grid, so the sheet keeps 4 texels per game unit and `CharacterLook` scales it down smoothly instead of snapping to one texel per art pixel (that mangled the eyes). Sprites are drawn 1.25× the hitbox, about 1.3 tiles tall like Kenney's characters; collision is unchanged.

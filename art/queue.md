# Art queue

To run it, tell Claude Code on the Mac: **"Work through art/queue.md."**

## Rules for the agent

1. Work on the `art` branch. Take `todo` items from the top. Don't wait for approval.
2. Read `art/STYLE.md`. Generate with Codex's built-in image tool on the ChatGPT sign-in, never with an API key. Check `codex exec --help` for current options. A starting point:
   `codex exec -C . -s workspace-write "<prompt>. Save the image to <path>." -i <reference.png>`
3. Save the original as the item's **Source** file. **Scratch images** (rejected attempts, intermediate generations) must stay outside the repo — save them to a path outside the working directory, never to `assets/` or any tracked folder. `generated_images/` is gitignored and can be used as scratch space.
4. Check each result: open it in the Read tool and look for clipped edges, stray pixels, partial frames, or transparent areas that should be opaque. Also verify: real transparency, frame count, no frames touching, size and baseline consistent, matches the references. Then view it in the running game next to Cindy, with a screenshot.
5. At most 3 attempts per item. On an edit, attach the last attempt and say only what to change. If it still fails, or Codex hits a usage limit, keep the old art, set the status to `failed` or `blocked`, and say why under **Notes**.
6. Cut sheets with a script in `tools/`, as the other assets are. Change only how things look: no changes to hitboxes, tuning, level layouts or replays.
7. Run `scripts/test.sh`. Commit each asset on its own, with its status set to `done`.
8. When the queue is finished, export with `scripts/export_web.sh`, add a `docs/DEVLOG.md` entry, and list what changed and how to see each item in the game. Don't merge into `main`.

Statuses: `todo`, `done`, `failed`, `blocked`, `hold` (skip).

## Items

### 1. Carrot in the ground
- **Status:** done
- **Why:** drawn with code shapes in `game/objects/carrot.gd`. Small and static, so it is the test run for the pipeline.
- **Prompt:** one plump orange carrot planted upright, tip in the ground, leafy green top.
- **Layout:** single object.
- **References:** `assets/characters/source/cindy_source.png`
- **Source:** `assets/source/carrot_source.png`
- **Game file:** `assets/objects/carrot.png`, about 16x32 game units at 4 texels per unit, bottom center on the floor. Keep the sprout drawing for the regrow state.
- **Notes:**

### 2. Thrown carrot
- **Status:** done
- **Why:** code shapes in `game/battle/thrown_carrot.gd`.
- **Prompt:** the same carrot as item 1, lying flat, pointed tip to the right, leaves trailing left.
- **Layout:** single object.
- **References:** item 1's source, `assets/characters/source/cindy_source.png`
- **Source:** `assets/source/thrown_carrot_source.png`
- **Game file:** `assets/objects/thrown_carrot.png`, about 24x12 game units, centered (it spins in flight).
- **Notes:**

### 3. Honey pot
- **Status:** done
- **Why:** code shapes (`draw_honey` in `game/battle/thrown_carrot.gd`).
- **Prompt:** a small round clay pot of honey with golden honey dripping over the rim, no lettering.
- **Layout:** single object.
- **References:** `assets/characters/source/baby_bear_source.png`
- **Source:** `assets/source/honey_pot_source.png`
- **Game file:** `assets/objects/honey_pot.png`, about 18x18 game units, centered. Update every caller of `draw_honey`.
- **Notes:**

### 4. Title screen heroes
- **Status:** done
- **Why:** the title art still shows the old Cindy (bow, yellow scarf, satchel).
- **Prompt:** Cindy and Baby Bear running happily side by side to the right, Cindy on the left, a few yellow sparkles. Cindy and Baby Bear wear exactly what they wear in their sprite sheets.
- **Layout:** single picture, about 1536x1024.
- **References:** `assets/characters/source/cindy_source.png`, `assets/characters/source/baby_bear_source.png`, `assets/source/title_heroes_source.png` (for the pose only)
- **Source:** `assets/source/title_heroes_source.png` (replace)
- **Game file:** run `python3 tools/make_title_art.py`. Check the start screen at wide and tall window shapes.
- **Notes:**

### 5. App icon
- **Status:** done
- **Why:** cut from the title art, so it follows item 4. No image generation needed.
- **Do:** only if item 4 is `done`, update `CROP` and `ERASE` in `tools/make_icon.py` and run it.
- **Game file:** `assets/icon.png`
- **Notes:**

## Adding an item

Copy a block above. Say what it is, where it appears in the game and which family in `STYLE.md` it belongs to. For a new character, set the first sheet to your own review before queuing more frames of it.

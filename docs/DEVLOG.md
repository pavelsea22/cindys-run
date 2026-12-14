# DEVLOG

One entry per session: what I asked agents for, what they produced, what broke, what I changed. Newest first.

## 2026-12-13 — Pages graphics investigation

Pages run 77 deployed successfully. The release bundle contained the new Cindy sprite but omitted the gameplay pixel shader and its Level hookup. Restored both in a test checkout while preserving enemy throws. Headless tests cannot check the final GPU image.

## 2026-12-13 — CI on Node 24 actions

**Asked** whether the project used anything deprecated. GitHub Actions warned that `actions/checkout@v4`, `actions/cache@v4` and the upload/deploy Pages actions target the deprecated Node.js 20 runtime. Bumped them to checkout v7, cache v6, upload-pages-artifact v5 and deploy-pages v5, which all run on Node 24. No inputs changed. Godot 4.7.2 is still supported; 4.8 is out but upgrading the engine is a separate decision.

## 2026-12-13 — Prepare Pages release

Merged the art branch with the last fetched main in a separate clone. Kept both enemy targeting and the new throw sprites, and preserved both devlogs. The workspace blocked Git metadata writes and GitHub access, so publication needs a push from outside the sandbox.

## 2026-12-13 — Life bar clipping

Fixed player and boss meter placement at viewport edges, gave player markers more clearance and sized the touch toolbar after changing its labels. Added corner, zoom and two-player layout tests. The first pass used a transform method unavailable in 2D. Switched to the parent’s canvas transform after physics movement. The screenshot could not be retrieved for visual comparison.

## 2026-12-13 — Levels 2–4

**Asked** to bring the later levels up to Level 1’s standard. Added canyon and alpine parallax scenery, painted terrain palettes, a closer jungle canopy, and optional ledges with 11 extra carrots. Patched the existing scenes and matching layouts directly, preserving the lower routes.

**What broke** — The jungle lacked a platform texture, so the ledges share the meadow artwork. Moved several platforms after the bots overshot landings. All layouts and level tests pass. The untracked Level 1 replay still fails at tick zero, also reproduced on HEAD. The macOS display connection blocked visual verification.

## 2026-12-08 — SNES-style Cindy

**Asked:** switch the art guide to the selected 16-bit SNES look, make only Cindy's sheet, compare Level 1 screenshots, identify Godot rendering changes, and commit/push `snes-style` without merging.

**Done:** updated `art/STYLE.md`; generated the 8-frame Cindy source and 4-frame run source; rebuilt `assets/characters/cindy.png`. No other game art changed.

**Verified:** `python tools/make_sprites.py cindy` builds a 1024×176 sheet. `scripts/test.sh`: 200/211 passing. Eleven persistence/replay failures include user-data writes blocked in this environment, a 1.1 px replay-roundtrip drift, and the pre-existing untracked `rec_20261205_170352.json` drifting 992 px; replay fixtures were not edited.

**What broke:** Godot's CLI headless screenshot crashed on the dummy renderer, and the app launcher did not open a visible window, so Level 1 screenshots could not be captured. The checkout's `.git` is read-only, preventing a local branch/ref update. Prepared a commit in an isolated `snes-style` clone; push to GitHub failed because `github.com` could not be resolved in this environment.

## 2026-12-08 — SNES art style example

**Asked:** save the SNES-style Cindy example and generation instructions.

**Done:** added `art/snes/cindy_example.png` and `art/snes/instructions.md`.

**What broke:** downloading the earlier comparison sheet from Library failed due to DNS; generated a standalone SNES example from the comparison instead.

## 2026-12-07 — Art queue: items 1–5

**Asked:** work through `art/queue.md`.

**Done:**

1. **Carrot in the ground** — Generated `carrot_source.png` (upright carrot, tip down, pixel-art style matching Cindy). Wrote `tools/make_carrot.py` (64×128 px). Switched `carrot.gd` from code drawing to `draw_texture_rect`; kept the sprout fallback for the regrow state. See it in any level with a carrot pickup.

2. **Thrown carrot** — Generated `thrown_carrot_source.png` (carrot flat, tip right, leaves left). Wrote `tools/make_thrown_carrot.py` (96×48 px). Added sprite drawing to `thrown_carrot.gd`. See it in the dragon or gorilla boss fight.

3. **Honey pot** — Generated `honey_pot_source.png` (clay pot, golden honey dripping). Wrote `tools/make_honey_pot.py` (72×72 px). Updated `thrown_carrot.gd` and `touch_controls.gd` to use `draw_texture_rect` instead of `draw_honey` code. See it in any boss fight as Baby Bear (the touch throw button also updates).

4. **Title screen heroes** — Replaced `title_heroes_source.png` with new art showing Cindy in her current outfit (blue dress, pink scarf, gold bell) instead of the old bow-and-yellow-scarf design. Ran `make_title_art.py` to rebuild `heroes.png` and `splash.png`. See it on the start screen.

5. **App icon** — Ran `make_icon.py`; existing crop values frame the new Cindy cleanly.

**Tests:** 210/211 passing; the 1 failure is a pre-existing untracked replay drift, unrelated to these changes.

**Export:** `scripts/export_web.sh` could not run — web export templates not installed at the expected path.

## 2026-12-07 — Art pipeline: style guide and queue

**Me:** want art generated and put into the game without carrying files between ChatGPT and Claude.

**Delegated to Claude:** `art/STYLE.md` (written from the current sprites) and `art/queue.md` (rules for the agent and five first items), on the `art` branch. No art generated and no code changed yet; tests not run.

## 2026-12-08 — Throwing at snakes and monkeys

**Me:** with a snake or monkey nearby, Cindy / Baby Bear should be able to throw a carrot / honey pot at it, on a ballistic arc, and kill it.

**Delegated to Claude:** `EnemyThrows`, reusing the boss fights' thrown carrot; its numbers in a new `game/tuning/throw.tres`; the monkey's tumble out of its tree.

**Choices Claude made, to revisit:** auto-aim at the nearest enemy she faces; back turned means a miss; Walk mode throws by itself; dead enemies stay dead for the level; carrots pass through terrain.

## 2026-12-07 — Palms turning with the monkeys

**Me:** in the jungle, the monkeys' palm trees face the other way after Cindy passes.

**Done:** the palm's mirroring and position followed the monkey's `facing`. The palm is now fixed; only the monkey and its branch turn. Checked with a render of both directions.

## 2026-12-07 — Level 4: the jungle

**Me:** a fourth level, a jungle, with monkeys here and there throwing coconuts at Cindy and Baby Bear. Supplied a sprite sheet.

**Delegated to Claude:** cutting the sheet (`tools/make_monkey.py`), the level layout (`tools/levels/level_04.txt`), a jungle backdrop drawn in code, seven monkeys and their coconuts.

**Choices Claude made, to revisit:** one coconut hit is a death (angel); monkeys can't be defeated; they don't throw at a Walk-mode player who is standing still.

**Later:** I supplied a gorilla sheet: a boss at the end of the jungle who throws coconuts. Claude added the arena, alternating high lobs and low rolls, the G shortcut, and let carrots and honey break his coconuts; he takes 24 hits.

**Later:** I sent a jungle sprite sheet, and my son reported the jungle level felt slow on his Fire tablet.

- The slowness was the first jungle background: trees and vines drawn in code as many little shapes, about 2,100 draw calls a frame (other levels: about 25).
- Level 4 now uses the sheet: grass-and-stone ground, plants, palms for the monkeys, a baked forest picture behind, and its coconut. About 17 draw calls. The level scene was not rebuilt; the tilemaps are hidden and drawn over (`JungleSkin`).
- Not measured on the tablet itself. In a software renderer Level 4 still takes about 1.5x the frame time of the other levels (more pixels painted).

**What broke:** the first version of the new art showed white boxes (textures freed before drawing).

**Later:** I had ChatGPT generate meadow ground to a spec, and asked for it in Level 1. Grass, stone fill, floating platform, tufts, flowers and mushrooms (`tools/make_meadow.py`), drawn over the tilemaps as in the jungle; the jungle uses the new stones too. The stone fill as generated was not quite seamless, so the tool trims it to wrap. Level 1's scene got one line (`meadow = true`), no rebuild.

## 2026-12-07 — Snakes in Level 2

**Me:** snakes on the ground in Level 2; stepping on one means a bite and death, for either character. Supplied a snake sprite sheet.

**Delegated to Claude:** cutting the sheet (`tools/make_snake.py`), placing four snakes (it widened three short flats of Level 2 to make room to jump them), and making Walk mode stop in front of them.

**Later:** I asked for a bite to use the angel from the boss fights instead of a tombstone.

**Later:** I asked to be able to kill a snake by jumping on it. Landing from above kills it (the "stunned" frames, then gone) with a small bounce, `stomp_bounce_height` in the movement tuning.

**Choices Claude made, to revisit:** Easy mode dies too; snakes don't move; a killed snake stays gone until the level restarts.

## 2026-12-07 — The Evil Snowman

**Me:** supplied a snowman sprite sheet. A new boss at the end of Level 3 who throws snowballs at Cindy.

**Delegated to Claude:** cutting the sheet (`tools/make_snowman.py`), a flat arena added to the top of Level 3's last climb, the fight, and a shortcut (V, or Menu → Snowman!). Claude moved what the two bosses share into `Boss` and `BossBattle`, and renamed the dragon's tuning keys to match (`boss_health`, `attack_interval`, …; values unchanged).

**Choices Claude made, to revisit:** snowballs are lobbed at where you stand (move to dodge, unlike the dragon's jump); Walk mode gets low ones to jump; 5 player hits, 20 snowman hits, a throw every 2.2 s; the beaten snowman stays as a puddle with a hat.

**Later:** I asked for carrots to destroy snowballs. Claude made it plain contact (no aiming at them); the carrot is used up.

**Later:** I asked for carrots to fly the way Cindy faces when her back is to the boss (both bosses; Walk mode still throws at him).

**Later:** I asked for Baby Bear to throw pots of honey instead of carrots (drawn in code; same rules).

**What broke:** building the level before Godot had registered the new classes produced a broken scene; rebuilt after an import.

## 2026-12-07 — The dragon boss

**Me:** supplied a dragon sprite sheet. Put him at the end of Level 2, with a shortcut to get there; Cindy must beat him to go on, throwing carrots; both have a life meter (Cindy only during the fight); at zero she dies and respawns.

**Delegated to Claude:** cutting the sheet (`tools/make_dragon.py`), a flat arena added to Level 2 with a flag before it, the fight itself, a throw input (F, /, gamepad X, a touch button), and the shortcut (B, or Menu → Dragon!).

**Choices Claude made, to revisit:** Baby Bear fights too; carrots are unlimited and always hit; the dragon stays hurt after a death; 5 player hits, 20 dragon hits; Walk mode stands its ground and throws by itself; Easy mode takes the same damage as Normal.

**Later:** I supplied a six-frame fireball sheet; Claude animated it (grows out of the mouth, then flickers). The hit area is unchanged.

**Later:** I supplied a collapse-to-angel sheet for when Cindy loses the fight. Claude replaced her battle tombstone with it and delayed the respawn until the angel is gone; falls and Baby Bear still get the tombstone.

**Later:** I noticed the jump trail cut through Cindy when she jumped on the spot in the fight; it is now hidden there.

**Later:** I asked for the jump trail to be off everywhere, with a menu switch (T still works), and supplied Baby Bear's angel sheet so he floats up too. The menu got a little tighter to fit the new row.

**Later:** I asked for a bigger, beautiful door to appear behind the dragon when he is beaten, replacing the small one. Claude drew it in code (`tools/make_door.py`) and made the way past him open only once the door has.

**Later:** I asked for him to fly up sometimes to match Cindy's jumps and shoot from up there. Claude made half of jumps launch him; air fire levels out above a standing player (jump the ground fire, stay down for air fire); Walk-mode jumps don't launch him.

**What broke:** the sheet's last fire frame has the flame fused with the jaws, so the dragon repeats the third frame and only the flame is cut from the fourth.

## 2026-12-07 — Cindy's run: legs that alternate

**Asked:** Cindy's legs didn't cross when running.

**Found:** all four run frames in the new sheet had the same leg forward, so the legs scissored without swapping. Pavel made a 4-frame run cycle (`assets/characters/source/cindy_run_source.png`: contact, passing, contact, passing, far leg shaded); its two contact poses still had the shaded leg behind.

**Done:** `tools/make_sprites.py` takes an optional `<id>_run_source.png` that replaces frames 2-5, scaled to the main sheet's run height and without shadow removal (the shaded leg would look like a shadow). For Cindy it swaps the leg shading in run frames 3-4 (each leg recolored as a whole region inside the outline), so the shaded far leg leads in the second half and the legs really alternate.

**What broke:** nothing; 164 tests pass.

## 2026-12-07 — New Cindy sprites

**Me:** made a new 8-frame Cindy sheet (blue dress, pink scarf, bell).

**Delegated to Claude:** replaced `assets/characters/source/cindy_source.png` and rebuilt `assets/characters/cindy.png` with `tools/make_sprites.py`; adjusted Cindy's `ART_PIXEL` (10.7 → 10.35) so she's the same height on screen as before, so hitbox, camera and feel are untouched. Checked in a screenshot next to Baby Bear and Piggy. The title screen art and the app icon still show the old Cindy.

**What broke:** nothing; 164 tests pass.

## 2026-12-06 — Answers picked with up / down

**Asked:** pick answers with W / S and the Up / Down arrows; more intuitive.

**Done:** `InputFrame` gained `move_y` (W/S, Up/Down, D-pad, left stick); movement ignores it, and replay files only store it when used, so old replays load unchanged. In a conversation up / down (or left / right) moves the highlight. W and Up are jump keys too, so a jump pressed together with up / down only moves; Space, Enter (now also player 2's jump), gamepad A and the touch jump button pick. One-button play is unchanged.

**What broke:** nothing; 164 tests pass.

## 2026-12-06 — Baby Bear joined by accident mid-level

**Asked:** playing alone, pressing the arrow keys while talking to Piggy brought Baby Bear in when the talk ended. He should only join when Up is pressed at or near the start.

**Done:** "press jump to join" worked at any time, so Up (player 2's jump) joined him mid-talk, frozen until it ended; his arrow keys then answered Piggy. Now player 2 can join only in the first 10 s of a level (`Level.JOIN_SECONDS`), never while talking, recording or after finishing; the "press Up to join" hint shows only while joining is possible. The touch 2P switch still allows joining any time (it's deliberate). Playing alone, the arrow keys still answer in a conversation without joining.

**Open:** Baby Bear still has to rejoin at the start of every level; carrying the roster across levels is on the list.

**What broke:** nothing; 161 tests pass.

## 2026-12-06 — Speech bubble arrows showed as a box in the browser

**Asked:** a "wrong character" next to the highlighted answer (desktop browser).

**Done:** the highlight marker and Piggy's "more" arrow were the characters ▶ and ▼, which the web build's font doesn't have (the Linux screenshots hid it: a system font filled in). Both are now small triangles drawn as textures, so they look the same everywhere. Checked the rest of the UI text for other characters outside plain ASCII: none besides the menu's "−", which the font has.

**What broke:** nothing; 158 tests pass. Lesson: check UI text in the real web build, not only desktop screenshots.

## 2026-12-06 — Piggy's real sprites

**Me:** made an 8-frame Piggy sheet (idle, idle, run x4, hop, idle) in ChatGPT.

**Delegated to Claude:** `tools/make_sprites.py` handles Piggy too (her own 52 x 36 frame, centered on the body rather than the head); source in `assets/characters/source/piggy_source.png`, output `assets/characters/piggy.png`. She idles with a little head turn, faces the players, and after "you may go" trots off to the left in her run frames and fades out (drawing only; nothing the players or replays depend on). Checked with screenshots.

**What broke:** nothing; 158 tests pass.

## 2026-12-06 — Level 1 cut to 60%

**Asked:** make Level 1 60% of its size; it takes too long to reach Piggy.

**Done:** cut the middle of `tools/levels/level_01.txt` (old columns 59–140: the high platform, the long hill, two checkpoints and a carrot), 208 → 126 columns. The two pieces join at the same floor height. Kept the start, the first gaps and checkpoint, and the whole run-up to Piggy and the door. Before rebuilding, built the old layout to a temp folder and confirmed the scene had no hand edits to lose; `tools/build_levels.gd` now takes `--out=<dir>` for that. Layout rules OK; both level bots finish it, with and without the story.

**What broke:** nothing; 158 tests pass.

## 2026-12-06 — Home Screen icon: Cindy

**Asked:** an icon for when the web page is added to the iPhone Home Screen, using Cindy.

**Done:** `tools/make_icon.py` crops Cindy's head, ears and bow from the title art, scales it with sharp pixels onto the title screen's sky, and writes `assets/icon.png` (1024 x 1024, opaque, since iOS turns transparency black; a margin for the rounded corners). It's now the project icon, which the web export turns into the Home Screen icon and the browser tab icon; desktop and Android builds use it too.

**What broke:** nothing; 158 tests pass.

## 2026-12-06 — Music stops when the browser is in the background

**Asked:** the music kept playing with the browser minimized.

**Done:** the web page's audio setup (`html/head_include` in `export_presets.cfg`) asks iOS for "playback" audio so music plays with the silent switch on, which also lets it play in the background. It now suspends the game's audio when the page is hidden (switching apps, minimizing, locking the phone) and resumes it on return; if the browser wants a tap first, the existing first-tap unlock does it. Checked in Chromium by hiding and showing the page: running → suspended → running.

**What broke:** nothing; 158 tests pass.

## 2026-12-06 — Loading screen fits phones held upright

**Asked:** the splash was cut off on a phone browser (portrait).

**Done:** the browser's loading screen showed the 16:9 splash in Cover mode, so a tall phone kept only the middle. `web/title_loader.js` now lays out the three title layers (scenery, characters, banner) with the same rules as the in-game start screen, for any window shape; `scripts/export_web.sh` copies it and the layers into the build. On the web, Godot's own boot splash after loading is off (`show_image.web=false`), so there's no cropped flash before "Tap to play". Checked with screenshots in Chromium at iPhone, iPad and desktop sizes (Safari's engine wasn't available here).

**What broke:** nothing; 158 tests pass.

## 2026-12-06 — Piggy: a first try at adventure (behind the Story switch)

**Asked:** make it a bit of an adventure game: Cindy meets Piggy at the end of Level 1; speech bubbles, a choice of answers; Piggy says turn back, there's a Monster ahead; Cindy asks questions and eventually gets past. Placeholder art until Pavel's sprites. On main, behind a menu switch.

**Done:**
- Menu → Story On/Off (saved; off by default, so nothing changes until it's switched on). Toggling mid-level takes effect at once.
- Piggy stands three blocks before Level 1's door. Walking up to her starts the talk; both players freeze and the camera keeps her in shot. An invisible wall behind her stops anyone sneaking past until she says "you may go".
- Conversation lives in `game/story/piggy.json` (edit the words there). Left/right moves the highlight, jump picks; either player can answer; answers can be tapped. Answered questions drop out of the list, so jump alone (one-button play) gets through: questions first, then "Let me pass".
- Driven by input frames, so replays and bots work through it; replays now remember the Story setting. The level bots play Level 1 with the story on too.
- Placeholder pig drawn in code; drop `assets/characters/piggy.png` (feet at bottom center, facing left) and it's used instead. `P` in the layout places her, so a rebuild keeps her; `level_01.tscn` was edited by hand, not rebuilt.

**Open:** design.md still lists dialogue as out of scope; there is no Monster yet. Taps on answers aren't recorded in replays (only keys/gamepad/touch buttons are).

**What broke:** nothing shipped broken; a test tapped one tick too early, and the first bubble layout was too wide and covered the players (caught from screenshots). 158 tests pass.

## 2026-12-06 — Fixes from an outside code review

**Asked:** check a ChatGPT review of the project and fix what holds up.

**Done:** all four findings were confirmed in the code. Fixed three, each with a test that fails on the old code:
- Players in walk mode kept walking after the level was complete (the assist ignored the neutral input). `PlayerController.frozen` now stops input and the walk assist; `Level._complete()` sets it.
- Replays saved `spawn_position` as the start, but a checkpoint moves it mid-run, and easy mode can respawn a player next to their partner. The recorder now saves where each player actually stood when recording began.
- The Music autoload wrote `user://settings.cfg` directly, so music tests changed the real setting. It now reads and writes through `GameSettings.path`.

**Not done yet:** replays still don't capture the carrot-length setting or reset level state (carrots, checkpoints, bubble timers) when recording starts. Plan: make C reload the level and record from a clean start, and save `carrot_seconds` in the replay. Also: keep Baby Bear joined across levels.

**What broke:** nothing; 135/135 tests pass.

## 2026-12-06 — In-game menu (Misha's first feature request)

**Misha:** wants carrot power to last 15 seconds.

**Delegated to Claude:** a menu reachable without a keyboard (Menu on the touch bar, a corner Menu button on computers, Esc) that pauses the game. Rows: carrot power 3–15 s in one-second steps, each player's Normal / Easy / Walk, music, Back to game. Settings are saved on the device (`GameSettings`, same file as the music switch), so 15 s and Walk mode stick between visits. The carrot tuning file keeps its 6 s default; the menu only overrides it. 133 tests pass.

**What broke:** settings saved by one test leaked into the next test's level; tests now use a throwaway settings file (a GUT pre-run hook) and levels made by tests never read settings from disk.

## 2026-12-06 — Easy mode on the tablet

**Me:** asked for a way to change the mode on Misha's tablet without a keyboard.

**Delegated to Claude:** an Easy button at the start of the touch bar (one per player in 2P: "Cindy: Walk", "Bear: Normal") that steps Normal → Easy → Walk, dimmed on Normal. The setting is now remembered for the session, so it survives Restart, Next level and Baby Bear joining later (keys 1 / 2 too). 124 tests pass.

## 2026-12-06 — Title art from ChatGPT, in layers

**Me:** made a splash image in ChatGPT that's more fun than the drawn one. After the first try, I didn't like the blue bars beside it in a wide browser window, so I had ChatGPT redo it as three layers: scenery, the two characters, and the title banner.

**Delegated to Claude:** `tools/make_title_art.py` trims and shrinks the layers (256 colors) and composes the 1920 x 1080 boot splash, which now fills the window (Cover mode; a CSS rule in the web export makes the browser's loading screen do the same). The browser's "Tap to play" screen (`StartScreen`) lays the layers out for any window shape: scenery across the bottom, characters on its grass, banner above them, the prompt in a pulsing pill on the dirt. Checked with screenshots at 16:9, ultrawide, 16:10, iPad and iPhone shapes. `tools/make_splash.py` is gone. 118 tests pass.

**What broke:** the prompt first came out invisible: a wrapping label with no width yet measured itself 1,447 units tall and centered its text off the screen. On a tall phone screen the banner first floated far above the characters; it now stays close to them.

## 2026-12-06 — One-button play (easy + walk)

**Me:** Misha struggles to control the game with one hand: he always stops before jumping and has to work out which keys to press.

**Delegated to Claude:** a third step on each player's easy-mode key (off → easy → easy + walk). With walk on, the character walks forward on its own and waits at the edge of each pit, so jump is the only button. A tap gives a full jump that leaves at running speed, and an air brake lands it on narrow platforms instead of drifting past. Arrows still steer. Recorded in replays as `"walk": true`. Proof: a test bot that never touches a direction, only taps jump when it has stopped, finishes all three levels as both characters with zero falls (118 tests).

**What broke on the way:** from a standstill at the edge, jumps fell short of gaps that need a run-up (fixed by leaving at running speed); then carrot-powered floats sailed past 3-block stair steps and landed on a ledge's last pixel (fixed by the air brake).

## 2026-12-06 — Our own splash screen

**Me:** asked whether the Godot splash is required (it isn't; Godot is MIT, it just needs credit), and to replace it with Cindy and Baby Bear.

**Delegated to Claude:** `tools/make_splash.py` draws the title, the two characters and Level 1's grass on one pixel grid; project settings use it in Cover mode on the sky color. Godot's license credit added to the README.

## 2026-12-05 — RIP Cindy: tombstone and funeral march

**Me:** asked for a tongue-in-cheek temporary tombstone when Cindy dies ("RIP / Cindy / 2026-2026"), and the first couple of bars of the famous funeral march, synthesized to sound like the main theme.

**Delegated to Claude:**
- `Tombstone` (`game/objects/tombstone.gd`), drawn in code: a slightly tilted, cracked stone with a carrot left in front. It pops out of the ground where the player last stood (a small overshoot), stays up for 6 s, then sinks away. Each player gets one at a time, with their own name (Baby Bear gets one too). Visual only: no collision, so replays are unaffected.
- `PlayerController.died(last_floor_feet)`: emitted only on a fall, not on R reset or replay resets. `Level` puts up the tombstone and plays the march.
- The march: the first two bars of the melody of Chopin's Funeral March (Piano Sonata No. 2, 1839, public domain), in `tools/make_music.py` with the theme's synth: 50% square lead with slow vibrato, low triangle B-flat, soft chords alternating B-flat minor and G-flat, a muffled drum on each beat. 100 BPM (first try was 84; I asked for a bit faster), 6.0 s, `game/audio/funeral_march.ogg`. The theme pauses meanwhile and resumes where it left off; nothing plays with music off; a second fall doesn't restart it.
- Tests: the rise/stand/sink curve (unit), tombstone placement, one per player and removal (integration), march pause/resume and music-off (music). 108 tests pass.

**What broke:** the first carrot was hidden under the grass (the stone is drawn behind the tiles and leans left); caught from a screenshot and moved to the right side. The theme's .ogg came out with different bytes when the generator re-ran (same samples, re-encoded), so it was left as it was.

## 2026-12-05 — Cindy and Baby Bear get real art

**Me:** generated sprite sheets for both characters in ChatGPT (Claude wrote the prompt so the format would fit: 8 frames in a row, Kenney style) and asked Claude to put them in.

**Delegated to Claude:** `tools/make_sprites.py` (strip drop shadows, align feet and heads, resize), `CharacterLook` drawing the sheet with idle/run/jump/fall from a pure `CharacterAnim`, and `docs/art.md` with the prompt and steps.

**What broke:** reducing the art to one texel per "pixel" mangled the eyes: generated pixel art is not on a true grid (the pixel size drifts from 10 to 11.5 between frames). Keeping 4× resolution and scaling smoothly in Godot looks like the original. Sprites draw 1.25× the hitbox so they match Kenney's proportions. 100 tests pass.

## 2026-12-05 — Three full-length levels

**Me:** asked to double Level 1 and add two more levels of the same size.

**Delegated to Claude:** text layouts for three 208 × 18 levels (grass, sand with cacti, snow with snowmen, each with its own sky), a generalized generator (`tools/build_levels.gd`), a layout checker (`tools/check_layouts.py`), and level progression: finishing Level 1 or 2 continues to the next, Level 3 says "You did it!". Main routes are carrot-free; carrots are optional until the twist is chosen.

**How the levels were made fair:** the autopilot test (every level, both characters, real physics) failed on the first drafts, and each failure was traced to a design pattern, turned into a checker rule, and fixed everywhere:
- chained 3-block gaps between 3-block islands (the autopilot jumped half a body early; made it jump from the edge like a good player, and reduced 3-gaps);
- a 3-block gap with a step up, or a 2-block gap two blocks up (at the limit of the jump);
- short landings after a step down: the player jumps off the high step and overshoots into the next pit; now at least 5 blocks, and a 2-block drop became two 1-block steps.

**Result:** the autopilot finishes all three levels as both characters with zero falls (about 40–45 s each); 96 tests pass.

## 2026-12-05 — Jitter when Cindy stops (Safari on Mac)

**Me:** reported Cindy's outline jittering briefly after she stops moving.

**Cause (measured by Claude):** physics runs at 60 Hz, but browsers draw at their own, uneven rate. Without interpolation, a drawn frame shows the last physics position, so some frames repeat and others jump double (6.4 px instead of ~3.2 px in a 90 fps test). That's visible while running and while the camera eases in after a stop.

**Fix:** Godot's physics interpolation (`physics/common/physics_interpolation`), which draws positions between physics ticks. Teleports (respawn, bubble start, joining, camera snap) call `reset_physics_interpolation()` so they don't slide. Measured from rendered frames: per-frame step std-dev 1.16 → 0.53 px, no double jumps. Simulation and replays are unchanged (interpolation is drawing only). Not verified on Safari itself.

## 2026-12-05 — Bug: carrot outline stuck after the power ended

**Me:** reported that Cindy kept her orange outline after carrot power ran out.

**Cause (found by Claude):** the power timer counts down by 1/60 s, and its last tick can leave a tiny positive remainder (~1e-9), which still draws the outline. On the next tick it becomes exactly 0, but the look's setter only redrew when `is_equal_approx(new, old)` was false, and 1e-9 vs 0 counts as equal. No redraw, so the outline stuck. The movement boost itself had ended correctly; only the drawing was stale.

**Fix:** redraw whenever the outline's visible state changes (on, off or blink), and snap remainders under 1e-4 to 0. Regression test written first; confirmed it fails on the old code and passes on the fix.

## 2026-12-05 — Session 7: drifting clouds

**Me:** asked for clouds that slowly move across the sky.

**Delegated to Claude:** `Clouds`: two `Parallax2D` layers that repeat forever and auto-scroll left (far: smaller, paler, 5 px/s, follows the camera 35%; near: 11 px/s, 60%). Kenney's pack only has full-width background bands, so each cloud is drawn pixel by pixel in code (cumulus bumps, rounded ends, a shaded underside) at the tiles' pixel scale so it matches. Seeded per level, so the sky is the same every time; purely visual, so replays are unaffected.

**What broke:** the first placement put clouds high in the sky, above what the phone's zoomed-in camera shows; caught from a screenshot (no clouds visible) and moved down. The first shapes looked flat; iterated on a sheet of generated clouds.

## 2026-12-05 — Session 6: music

**Me:** wanted music; asked whether "Popcorn" (Gershon Kingsley, 1969) is public domain. It isn't (US copyright to 2064, EU to 2089), so I had Claude pick an option.

**Delegated to Claude:** an original chiptune theme composed and synthesized in code (`tools/make_music.py`: notes, chords and drums as text; square-wave lead, triangle bass, synthesized kick, snare and hi-hat; tails wrap around so the loop is seamless; ffmpeg encodes Ogg Vorbis, 29 s, 252 KB). A `Music` autoload loops it across scenes, with an on/off switch (N, or a Music button on touch screens) saved in `user://`. Claude couldn't listen to it, so it checked loudness per bar and the loop seam numerically and sent me a preview to approve. I approved it.

**Then:** on the iPhone, the music started "on its own" a while into playing. iOS only unlocks audio when a finger lifts (touchend), not when it presses, and I had started by holding ▶. Added a "Tap to play" start screen in the browser build (once per visit, level held until then), so the first interaction is a full tap and music starts immediately. Verified in emulated mobile Chrome: audio suspended under the start screen, running after one tap.

**Also:** Safari on my Mac showed the phone controls and the phone zoom: Godot's touchscreen check says yes there. The browser build now asks whether the main pointer is a finger (`matchMedia('(pointer: coarse)')`), and the controls also appear on the first real touch (touches emulated from mouse clicks carry device -1 and are ignored).

**And in the Godot window on my Mac:** the same phone controls and zoom. Root cause for both: the project's "emulate touch from mouse" setting (needed for M-key testing) makes `DisplayServer.is_touchscreen_available()` return true on every computer. Replaced it with a pure, tested rule: browser → pointer type; native → mobile OS and no gamepad (so the Anbernic, whose built-in buttons are a gamepad, gets no on-screen buttons).

**What broke first:** no music on my iPhone. My phone was on silent, and iOS Safari mutes Web Audio in silent mode; iOS also only allows audio to start on certain events (touchend, not touchstart). Fix in the web page's head: set `navigator.audioSession.type = 'playback'`, and track the page's AudioContexts to resume them on touchend/click/keydown. Verified in headless Chrome with the default autoplay policy: the audio context is suspended before the first tap, running after it.

## 2026-12-05 — Session 5: touch controls for phones and tablets

**Me:** asked for a mobile-friendly, touch-controlled version.

**Delegated to Claude:** touch controls that fit the existing input design: a pure `TouchState` (button layout, finger tracking, sliding between ◀ and ▶, a big right-side jump zone in 1P), a `TouchInputSource` per player, and a `MergedInputSource` so each player's keyboard, gamepad and touch buttons all work at once. `TouchControls` draws the buttons in the game's canvas (so they scale with the screen), adds Restart / Next / 2P / Full, and asks you to turn the device sideways in portrait. 2P splits the controls by edge for two people on a tablet; Baby Bear joins with his jump button, and switching back to 1P removes him. Shows itself on touch screens; M shows it on a computer.

**Feedback from my iPhone:** graphics too small (Safari's bars take a lot of height). The camera now zooms 1.6× while touch controls show (about 10 blocks of height instead of 17); the bubble leash scales with it. Computer zoom is unchanged, so recorded replays are unaffected.

**Verified:** 15 new tests (11 unit, 4 integration driving Level 1 through touch events), 75 total. Exported the web build and drove it in headless Chrome emulating an iPhone in landscape with real touch events (hold ▶, then a second finger on jump): Cindy ran and jumped. Screenshots checked for landscape, portrait and 2P; fixed overlapping player labels and a gray area outside the level in portrait.

## 2026-12-05 — Session 4: web build on GitHub Pages

**Me:** asked for a playable web build first (before the twist), then carrot power.

**Delegated to Claude:** a Web export preset (single-threaded, so GitHub Pages works without the cross-origin headers threaded builds need; tests, tools and GUT excluded, so the game package is ~90 KB), `scripts/export_web.sh`, and a CI pipeline: tests → export → deploy to GitHub Pages on every push to `main`, caching only the web templates out of the 1.3 GB template bundle. Verified locally by serving the export and driving it in headless Chrome with Playwright: it boots, Cindy runs and jumps, Baby Bear joins. The browser HUD hides tuning/recording keys, since saving doesn't work there.

**Chose GitHub Pages over itch.io** for now: no account or API key needed. itch.io can come later.

**Then carrot power (twist prototype 1):** a `PowerUps` object passed into the pure `Movement.step` (jump height scale, float fall speed while holding jump), a `Carrot` pickup that regrows, a carrot lab room built to prove the power matters (a 4-block wall, a 6-block gap that needs the float, one carrot for two players at the end), two carrots in Level 1 added without regenerating the level (tilemap data verified byte-identical), and carrot numbers in the tuning panel (now generic: any tuning resource). Tests show a normal jump can't clear the lab wall and a carrot jump can; a quick simulation showed the gap needs the float, not just the big jump. 60 tests.

## 2026-12-05 — Session 3: Level 1, checkpoints, exit, bubble

**Me:** decided the co-op rules: the level completes when both players are at the door, checkpoints are shared, a player left far behind is pulled along (bubble), and the art is Kenney's free Pixel Platformer pack.

**Delegated to Claude:**
- Moved all shared gameplay out of the test room into a `Level` base; the test room is now just an ASCII-built `Level`.
- Vendored Kenney's Pixel Platformer (CC0) and generated a TileSet with solid and one-way collision, then Level 1 (104 × 18 blocks: steps, gaps of 2–3 blocks, an optional high route over planks, two checkpoints, a door at the top of the stairs) as a normal `.tscn` I can edit in Godot. Tiles are 18 px drawn at 32 px, so the world grid and my tuning stay in 32 px blocks.
- Checkpoints, the door (with "Cindy is at the door, waiting for Baby Bear"), a level-complete banner, easy-mode respawn next to the partner, and the bubble.
- Tests: level checks, an autopilot that must finish every level with both characters' tuning, and integration tests for checkpoints, the exit and the bubble. 52 tests, under a second with `--fixed-fps 60`.

**What broke:**
- kenney.nl is not reachable from the agent's sandbox; it fetched the same CC0 pack from a public GitHub mirror and checked `License.txt`.
- A test freed a player the level still tracked and crashed the engine; added `Level.remove_player()`.
- The level check matched `level_exit.tscn` as a level (pattern `level_*.tscn`); objects moved to `game/objects/`.
- The first bubble was invisible: the camera frames only active players, so the bubble floated in from off-screen for seconds. It now starts on screen, 420 px from the leader.

**Next:** play Level 1 with Misha; record a full-level replay; the twist prototypes.

## 2026-12-05 — Session 2: replay recorder and replay tests

**Me:** chose replay tests as the next step, ahead of levels and the twist.

**Delegated to Claude:** the whole replay system. Press C in the test room to record every player's inputs and path to `tests/replays/*.json`; each file becomes a parameterized GUT test that replays the inputs with real collision and compares positions per tick within 2 px; `scripts/rerecord_replays.sh` approves an intended change. Also a round-trip test (record a scripted run, replay it, paths must match within 0.05 px), an example replay, and `--fixed-fps 60` so tests don't run in real time.

**Design choices:** recording resets players and holds them still for 10 ticks first, so the recording and the replay start from an identical state (otherwise `is_on_floor()` differs on tick 0 and jumps shift by a tick). Failure messages name the first drifting tick and any tuning values that changed since recording.

**What broke:** the re-record tool hung silently. It freed the runner while still inside the runner's own `finished` signal; GDScript resumes an `await` synchronously inside the emit. Found by switching to unbuffered `printerr`; fixed by waiting one physics frame before freeing.

**Verified:** 38 tests pass, twice in a row. Setting Cindy's jump height from 80 to 90 makes the example replay fail at tick 102 with "tuning changed since recording: jump_height 80.0 -> 90.0".

**Next:** I tune the feel by hand, then record 3–4 real replays to replace the example.

**Later in session 2:** I tuned Cindy (run speed 160 → 150, ground accel 1600 → 1850) and recorded the first real replay, a 43-second run across the whole room with 27 jumps (`cindy_full_course.json`), replacing the scripted example. Recorded on my Mac (Apple Silicon), replayed in CI on Linux (x86): max drift 0.007 px over 2,574 ticks. Claude caught that Godot's ResourceSaver drops values equal to the script defaults, so `cindy.tres` had shrunk to my two changed values; the tuning panel now writes every value explicitly (`MovementTuning.save_explicit`, with tests).

## 2026-12-05 — Session 1: design, architecture, first movement

**Me:** wrote the goals and constraints; made every design call (co-op, Kirby feel, zooming shared camera, per-player easy mode, 3 levels, Baby Bear as player 2); shelved the level editor and beatability bot; chose Godot collision over custom collision, GUT for tests, separate tuning per character, loose agent rules for now.

**Delegated to Claude:**
- Asked questions and pushed back on scope (60–90 hours can't fit an editor, a bot and a twist), then drafted the design doc from my answers.
- Researched platform constraints: GDScript only (Godot 4 can't export C# to the web), Compatibility renderer, 4:3 screen on the Anbernic RG 406V.
- Proposed the architecture (input frames from swappable sources; pure movement step; tuning resources), which I critiqued and settled.
- Built the first playable: movement with coyote time, jump buffering and variable jump height; Cindy and Baby Bear placeholders; a test room; a zooming shared camera; an in-game tuning panel that saves to `.tres`; 29 GUT tests; CI.

**What broke:** the first test-room layout had platforms 3 blocks apart with a 2.5-block jump, and a 5-block gap no one could clear. Caught by checking jump math before writing the map, not by a test. The tuning panel showed a stray "Resource" header and the HUD ran under the panel; caught from a headless screenshot.

**Later in session 1:** on a Mac, Godot 4.7 runs the game embedded in the editor at a fixed size, and stretch scaling made the tuning panel huge once the game was enlarged. Added `UnscaledLayer` so debug UI stays at normal size while the world scales; the game now opens maximized; adopted the editor's formatting of `project.godot`.

**Next:** tune the feel by hand; then record replay tests that lock it.


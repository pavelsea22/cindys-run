# Cindy's Run

A forgiving, Kirby-feel 2D co-op platformer in Godot 4.7: Cindy the bunny and Baby Bear, on one screen, for a parent and a kid to play together.

Built as a hands-on project in agentic development. The [design doc](docs/design.md), [architecture](docs/architecture.md) and [DEVLOG](docs/DEVLOG.md) record what was decided, what was delegated to AI agents, what broke and what changed. [LEARNINGS](docs/LEARNINGS.md) is my own take on what the project taught me, and [INTERESTING_BUGS](docs/INTERESTING_BUGS.md) writes up the bugs worth remembering.

## Status

Three levels, playable start to finish in co-op: grass, sand and snow, each 208 blocks long with three or four checkpoints, getting harder as they go. Finishing one leads to the next. Both players must reach the door; a player left far behind floats back in a bubble. A test room and a carrot lab remain for feel tuning, recording replays and the carrot-power prototype.

## Play it

In a browser: **https://pavelsea22.github.io/cindys-run/** (rebuilt by CI on every push to `main`). Click the game once so it gets the keyboard. Gamepads work in Chrome and Firefox after you press a button.

**On a phone or tablet** (landscape; the view zooms in so everything is bigger): on-screen ◀ ▶ bottom-left and jump bottom-right; touching anywhere on the right side also jumps. The top bar starts with **Menu** (settings; the game pauses), then each player's easy setting (tap to step Normal → Easy → Walk; it stays set across levels), then Restart, Next, 2P, Full and Music (full screen; not supported on iPhone Safari). **2P** splits the controls: Cindy on the left edge, Baby Bear on the right, for two people on one tablet. On a computer, press **M** to show the touch controls and try them with the mouse.

## Run it from source

1. Install Godot 4.7 (`brew install --cask godot`).
2. Open this folder in Godot (Import → select `project.godot`) and press ⌘B on a Mac (F5 on Windows/Linux), or click ▶ at the top right.

| Action | Player 1 (Cindy) | Player 2 (Baby Bear) |
| --- | --- | --- |
| Move | A / D, or gamepad 1 | ← / →, or gamepad 2 |
| Jump | W or Space, or gamepad A | ↑, or gamepad A |
| Join | always in | press jump |
| Throw at enemies and bosses (Cindy carrots, Baby Bear honey) | F, or gamepad X (hold) | /, or gamepad X (hold) |

The game opens maximized; resize the window and everything scales. Esc (or the small Menu button top-right) opens the menu: carrot power length (3–15 s), each player's Normal / Easy / Walk, music, story and jump trail; settings are saved on the device. F1 (fn + F1 on a Mac) shows the tuning panel, T (or the menu) turns jump trails on and off; they are off by default, 1 / 2 step through each player's easy mode (off → easy → easy + walk → off; with walk, the character walks by itself and stops at pits, so jump is the only button needed), R resets positions, − / = shrink or grow the debug text, and C starts or stops recording a replay.

## Snakes

Level 2 has four snakes on the ground. Touch one and it bites: you float up as an angel and come back at the last flag. Jump over them, or **land on one to kill it** (you bounce off), or throw at it from a distance (see below). With Walk on, your character throws by itself.

## Throwing at enemies

With a snake or monkey nearby, hold the throw button: Cindy lobs a carrot (Baby Bear a pot of honey) in an arc at the nearest one in front of you, and a hit kills it. With your back turned it flies the way you face. On touch screens the throw button appears when something is in range. With Walk on, throws happen by themselves. The range and arc are in `game/tuning/throw.tres`.

## Monkeys (Level 4, the jungle)

Level 4 is a jungle with monkeys up in the palm trees. When you come close, one lifts a coconut and lobs it at where you are standing: **keep moving**. A hit sends you up as an angel, back to the last flag. Throw back to knock them out of their trees. At the end waits the **Gorilla** (press **G**, or Menu → Gorilla). It is a boss fight like the others: he beats his chest, then takes turns between a high lobbed coconut (step aside) and a low rolling one (jump). Carrots and honey break his coconuts. Twenty-four hits and he leaps away. With Walk on he only rolls them. His numbers are in `game/tuning/gorilla_battle.tres`. With Walk on, they leave a player alone while it waits to jump. Their numbers are in `game/tuning/monkey.tres`.

## The dragon

A boss waits at the end of Level 2. Beat him and a grand door appears behind him (drawn by `tools/make_door.py`). Near him, each player gets a life meter and can throw carrots (hold the throw button; carrots go at him unless your back is turned, then they fly the way you face; with Walk on, throws happen by themselves, always at him). Jump over his fireballs; he opens his mouth before each one. Some of your jumps make him take off and follow your height: fire from the air flies level above your head, so stay down for that one (a flame grows at his mouth first). Walk-mode jumps don't send him up. Five hits and you respawn at the flag before the fight (first you turn into an angel and float up); he stays hurt. Twenty carrots and he flies away. **Press B** (or Menu → Dragon!) to go straight there. All the numbers are in `game/tuning/dragon_battle.tres`.

## The Evil Snowman

He waits at the end of Level 3. The fight works like the dragon's, but you dodge differently: he lobs snowballs at the spot where you are standing, so **move out from under them** (he raises the ball before each throw; with two players he takes turns). A carrot that meets a snowball in the air destroys it (and doesn't reach him). With Walk on, his snowballs come in low instead, to be jumped over. Twenty carrots and he melts, and the grand door appears behind the puddle. **Press V** (or Menu → Snowman!) to go straight there. His numbers are in `game/tuning/snowman_battle.tres`.

## Carrot power (twist prototype)

Eat a carrot for 6 seconds of power: a jump about 1.8× as high, and holding jump while falling floats you down. Carrots grow back after 8 seconds, so both players can get one. The **carrot lab** (press L) has a 4-block wall, a 6-block gap that needs the float, and a last wall with one carrot for two players. Level 1 has two carrots for fun. All four numbers are in `game/tuning/carrot_power.tres`, adjustable from the tuning panel.

## Editing a level

Levels start as text layouts in `tools/levels/level_0N.txt` (`#` ground, `=` plank, `1` `2` spawns, `C` checkpoint, `c` carrot, `D` dragon, `S` snowman, `z` snake, `m` monkey, `G` gorilla, `E` door, `b` `f` `t` decorations). `python3 tools/check_layouts.py` checks them against the jump rules, and `godot --headless --path . -s tools/build_levels.gd -- 2` builds `level_02.tscn` (overwriting hand edits to that level). After that you can also edit a level scene directly: open `game/levels/level_0N.tscn` in Godot. Paint ground on the `Ground` layer and decorations on `Decor` with the TileMap panel (any tile from the Kenney sheet; ground, crate and plank tiles have collision, planks are one-way). Move `Spawn1`/`Spawn2`, and drag `game/objects/checkpoint.tscn`, `level_exit.tscn` or `carrot.tscn` into the scene, with their origin on the floor. `scripts/test.sh` then checks the level still has its parts and that the autopilot can finish it.

Art: [Pixel Platformer](https://kenney.nl/assets/pixel-platformer) by Kenney, CC0. Cindy and Baby Bear were drawn with ChatGPT's image generator; `docs/art.md` has the prompt and how to turn a new sheet into game sprites (`tools/make_sprites.py`). The dragon, his fireball and the snowman were also drawn as sprite sheets, cut into frames by `tools/make_dragon.py`, `tools/make_fireball.py` and `tools/make_snowman.py`. The title art (start-up splash and browser start screen) was also made with ChatGPT, as separate layers that `tools/make_title_art.py` prepares.

Made with [Godot Engine](https://godotengine.org), © Juan Linietsky, Ariel Manzur and contributors, [MIT license](https://godotengine.org/license).

## Music

An original chiptune loop (C major, 132 BPM, 16 bars), generated by `tools/make_music.py` from notes written in the script, so the project owns it outright. Edit the notes and re-run it to change the tune (needs numpy and ffmpeg). N turns music on or off (the Music button on touch screens); the choice is remembered. The browser version opens with a "Tap to play" screen, because browsers only start sound after a tap or key press. On iPhone the game asks Safari to treat it as media playback, so music plays even with the silent switch on (use the Music button to mute).

## Web build

`scripts/export_web.sh` exports to `build/web/` (needs Godot's export templates: Editor → Manage Export Templates). It is single-threaded, so it runs on any static host, GitHub Pages included, without special server headers. To try it locally: `python3 -m http.server -d build/web 8000`, then open http://localhost:8000.

## Tests

```
scripts/test.sh
```

Runs every [GUT](https://github.com/bitwes/Gut) test headless: unit tests for movement, camera framing, input, the level builder and the replay format; integration tests that drive the real test room; and replay tests. CI runs the same script on every push.

### Replay tests lock the feel

1. In the test room, press **C**, play a move (a jump over the gaps, a coyote-time ledge jump), press **C** again.
2. The run is saved to `tests/replays/rec_<time>.json`. Rename it to say what it covers, and commit it.
3. From then on, any change that alters how that run plays out fails the tests, naming the tick where it drifted and any tuning values that changed.
4. If the change was intended: `scripts/rerecord_replays.sh`, review the diff, commit it with the change.

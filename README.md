# Cindy's Run

A forgiving, Kirby-feel 2D co-op platformer in Godot 4.7: Cindy the bunny and Baby Bear, on one screen, for a parent and a kid to play together.

Built as a hands-on project in agentic development. The [design doc](docs/design.md), [architecture](docs/architecture.md) and [DEVLOG](docs/DEVLOG.md) record what was decided, what was delegated to AI agents, what broke and what changed. [LEARNINGS](docs/LEARNINGS.md) is my own take on what the project taught me.

## Status

Week 1: Level 1 is playable start to finish in co-op, with checkpoints, a door both players must reach, and a bubble that brings back a player who falls far behind. A test room remains for feel tuning and recording replays.

## Play it

In a browser: **https://pavelsea22.github.io/cindys-run/** (rebuilt by CI on every push to `main`). Click the game once so it gets the keyboard. Gamepads work in Chrome and Firefox after you press a button.

**On a phone or tablet** (landscape; the view zooms in so everything is bigger): on-screen ◀ ▶ bottom-left and jump bottom-right; touching anywhere on the right side also jumps. The top bar has Restart, Next, 2P and Full (full screen; not supported on iPhone Safari). **2P** splits the controls: Cindy on the left edge, Baby Bear on the right, for two people on one tablet. On a computer, press **M** to show the touch controls and try them with the mouse.

## Run it from source

1. Install Godot 4.7 (`brew install --cask godot`).
2. Open this folder in Godot (Import → select `project.godot`) and press ⌘B on a Mac (F5 on Windows/Linux), or click ▶ at the top right.

| Action | Player 1 (Cindy) | Player 2 (Baby Bear) |
| --- | --- | --- |
| Move | A / D, or gamepad 1 | ← / →, or gamepad 2 |
| Jump | W or Space, or gamepad A | ↑, or gamepad A |
| Join | always in | press jump |

The game opens maximized; resize the window and everything scales. F1 (fn + F1 on a Mac) shows the tuning panel, T toggles jump trails, 1 / 2 toggle easy mode per player, R resets positions, − / = shrink or grow the debug text, and C starts or stops recording a replay.

## Carrot power (twist prototype)

Eat a carrot for 6 seconds of power: a jump about 1.8× as high, and holding jump while falling floats you down. Carrots grow back after 8 seconds, so both players can get one. The **carrot lab** (press L) has a 4-block wall, a 6-block gap that needs the float, and a last wall with one carrot for two players. Level 1 has two carrots for fun. All four numbers are in `game/tuning/carrot_power.tres`, adjustable from the tuning panel.

## Editing a level

Open `game/levels/level_01.tscn` in Godot. Paint ground on the `Ground` layer and decorations on `Decor` with the TileMap panel (any tile from the Kenney sheet; ground, crate and plank tiles have collision, planks are one-way). Move `Spawn1`/`Spawn2`, and drag `game/objects/checkpoint.tscn`, `level_exit.tscn` or `carrot.tscn` into the scene, with their origin on the floor. `scripts/test.sh` then checks the level still has its parts and that the autopilot can finish it.

`tools/build_level_01.gd` generated the first version of the level from text; re-running it overwrites hand edits.

Art: [Pixel Platformer](https://kenney.nl/assets/pixel-platformer) by Kenney, CC0.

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

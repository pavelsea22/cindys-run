# Cindy's Run

A forgiving, Kirby-feel 2D co-op platformer in Godot 4.7: Cindy the bunny and Baby Bear, on one screen, for a parent and a kid to play together.

Built as a hands-on project in agentic development. The [design doc](docs/design.md), [architecture](docs/architecture.md) and [DEVLOG](docs/DEVLOG.md) record what was decided, what was delegated to AI agents, what broke and what changed. [LEARNINGS](docs/LEARNINGS.md) is my own take on what the project taught me.

## Status

Week 1: Cindy and Baby Bear run and jump in a placeholder test room, with live feel tuning.

## Run it

1. Install Godot 4.7 (`brew install --cask godot`).
2. Open this folder in Godot (Import → select `project.godot`) and press ⌘B on a Mac (F5 on Windows/Linux), or click ▶ at the top right.

| Action | Player 1 (Cindy) | Player 2 (Baby Bear) |
| --- | --- | --- |
| Move | A / D, or gamepad 1 | ← / →, or gamepad 2 |
| Jump | W or Space, or gamepad A | ↑, or gamepad A |
| Join | always in | press jump |

The game opens maximized; resize the window and everything scales. F1 (fn + F1 on a Mac) shows the tuning panel, T toggles jump trails, 1 / 2 toggle easy mode per player, R resets positions, − / = shrink or grow the debug text, and C starts or stops recording a replay.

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

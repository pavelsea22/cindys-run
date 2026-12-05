# Architecture

Godot 4.7, GDScript, Compatibility renderer, physics at a fixed 60 ticks per second.

## The core idea: players never read devices

Every physics tick, each player receives one `InputFrame` (horizontal direction, jump pressed this tick, jump held). Where frames come from is swappable:

```
Keyboard half / gamepad ─┐
Replay file ─────────────┼─► InputFrame ─► PlayerController ─► Movement.step() ─► CharacterBody2D.move_and_slide()
Bot (v2) ────────────────┘                        │
                                     SharedCamera frames every player
```

This one rule gives us three things: player 2 is a second instance with a different input source; a replay test is a recorded file fed through the same code; a future beatability bot is just another input source.

## Pieces

| Piece | File | Responsibility |
| --- | --- | --- |
| `InputFrame` | `game/input/input_frame.gd` | One player's input for one tick; serializes to a dict for replays |
| `InputSource` + subclasses | `game/input/` | `DeviceInputSource` (keyboard half + gamepad), `ReplayInputSource` (recorded frames) |
| `MovementTuning` | `game/player/movement_tuning.gd` | Every feel number, as an editor-tunable resource; one `.tres` per character in `game/tuning/` |
| `Assists` | `game/player/assists.gd` | Easy-mode settings for one player; only movement and the level read it |
| `Movement` | `game/player/movement.gd` | Pure velocity step: state + frame + tuning + assists + dt → new velocity. No scene tree, fully unit-tested |
| `PlayerController` | `game/player/player_controller.gd` | `CharacterBody2D` glue: pulls a frame, calls `Movement.step`, then `move_and_slide()` |
| `CharacterDef` | `game/player/character_def.gd` | Name, placeholder look and tuning for Cindy or Baby Bear |
| `SharedCamera` | `game/camera/shared_camera.gd` | Frames all players; the framing math is a static function with unit tests |
| `AsciiLevel` | `game/levels/ascii_level.gd` | Builds placeholder block rooms from text, for feel testing only. Real levels will be TileMapLayer scenes |
| `TuningPanel` | `game/ui/tuning_panel.gd` | In-game sliders for every tuning value, with save back to the `.tres` file |
| `Replay` | `game/replay/replay.gd` | Replay file format (inputs + expected path per player), path comparison, tuning snapshots |
| `ReplayRecorder` | `game/replay/replay_recorder.gd` | Wraps each player's input in a `RecordingInputSource`; C in the test room starts/stops |
| `ReplayRunner` | `game/replay/replay_runner.gd` | Replays a file in its real level with real collision and collects each player's path |

## Decisions

1. **Collision uses Godot's `CharacterBody2D.move_and_slide()`.** Our code owns only the velocity math. Replays therefore match within a small tolerance, not bit for bit. Revisit if replay tests turn flaky.
2. **Tests use GUT** (vendored in `addons/gut`), run headless by `scripts/test.sh` locally and in CI.
3. **Each character has its own tuning file from day one,** so Cindy and Baby Bear can diverge later without code changes.
4. **No global singletons yet.** A player roster autoload will arrive with the level-select menu.
5. **Agent rules are loose for now** (see `AGENTS.md`) and will tighten once the feel is locked.

## Testing

- **Unit tests** (`tests/unit/`): movement rules, camera framing, the ASCII level builder, input frame serialization.
- **Replay tests** (`tests/replays/`): every `.json` there becomes a test. The runner replays the recorded inputs in the real level and compares each player's position on every tick against the recording, within 2 px. A failure names the first tick that drifted and any tuning values that changed since recording.
  - Determinism: recording resets players to spawn and holds them still for 10 ticks before capturing, so every replay starts from an identical resting state. A round-trip test (`tests/integration/test_replay_roundtrip.gd`) records a scripted run and replays it; the paths must match within 0.05 px.
  - Approving a feel change: `scripts/rerecord_replays.sh` re-simulates the inputs and overwrites the expected paths; commit the `.json` diff with the change.
  - Tests run with `--fixed-fps 60`, so physics runs as fast as possible rather than in real time.
- **CI:** GitHub Actions downloads a pinned Godot, imports the project and runs every test headless on each push.

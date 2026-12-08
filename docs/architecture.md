# Architecture

Godot 4.7, GDScript, Compatibility renderer, physics at a fixed 60 ticks per second.

## The core idea: players never read devices

Every physics tick, each player receives one `InputFrame` (direction, jump pressed this tick, jump held, throw held). Where frames come from is swappable:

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
| `InputSource` + subclasses | `game/input/` | `DeviceInputSource` (keyboard half + gamepad), `TouchInputSource` (on-screen buttons), `MergedInputSource` (one player's device + touch), `ReplayInputSource`, `RecordingInputSource` |
| `TouchState` / `TouchControls` | `game/input/touch_state.gd`, `game/ui/touch_controls.gd` | Pure button layout and finger tracking (1P and 2P layouts, unit-tested) / the layer that draws it, feeds it touch events, and adds Restart, Next, 2P and Full buttons and a portrait hint |
| `MovementTuning` | `game/player/movement_tuning.gd` | Every feel number, as an editor-tunable resource; one `.tres` per character in `game/tuning/` |
| `Assists` | `game/player/assists.gd` | Easy-mode settings for one player; only movement and the level read it |
| `Movement` | `game/player/movement.gd` | Pure velocity step: state + frame + tuning + assists + dt → new velocity. No scene tree, fully unit-tested |
| `PlayerController` | `game/player/player_controller.gd` | `CharacterBody2D` glue: pulls a frame, calls `Movement.step`, then `move_and_slide()` |
| `CharacterDef` | `game/player/character_def.gd` | Name, sprite sheet and tuning for Cindy or Baby Bear |
| `GameSettings` / `GameMenu` | `game/settings/game_settings.gd`, `game/ui/game_menu.gd` | Player-facing settings saved in `user://settings.cfg` (carrot power length overriding the tuning default, each player's easy mode, the Story switch, music on/off) / the pausing in-game menu that changes them (touch bar Menu, corner button, Esc). Tests point settings at a throwaway file (`tests/pre_run.gd`) |
| `Assists` / `AutoWalk` | `game/player/assists.gd`, `auto_walk.gd` | Easy-mode settings per player / the walk assist: a pure transform of the input frame (walk on, stop at edges, full jumps, air brake); `PlayerController` supplies the ground probes |
| `CharacterLook` / `CharacterAnim` | `game/player/character_look.gd`, `character_anim.gd` | Draws the sprite (or placeholder shapes), carrot glow, bubble and easy-mode star / pure choice of animation frame: idle, run by distance, jump, fall |
| `SharedCamera` | `game/camera/shared_camera.gd` | Frames all players: zoom eases with their spread; position uses a dead zone (moves only when the players' center leaves it, then exactly with them), clamped to the level. Framing and dead-zone math are static functions with unit tests |
| `Level` | `game/levels/level.gd` | Base for every level: players and joining, shared camera, shared checkpoints, the exit (all players must be inside), the pull-along bubble, HUD, tuning panel, replay recording, keys |
| Level scenes | `game/levels/level_01..03.tscn`, built from `tools/levels/*.txt` by `tools/build_levels.gd` | A `Level` root with `Ground` and `Decor` TileMapLayers (Kenney tiles drawn 32 px per block), `Spawn1`/`Spawn2` markers, `Checkpoint` and `Exit` instances. Edited in Godot's tilemap editor |
| `Checkpoint`, `LevelExit`, `Carrot` | `game/objects/` | Flag, door and carrot areas; `@tool` so they draw in the editor. A carrot regrows on a physics-tick timer, so replays stay deterministic |
| `PowerUps` | `game/powers/power_ups.gd` | Temporary boosts passed into `Movement.step` (jump height scale, float fall speed); neutral values change nothing |
| `CarrotPowerTuning` | `game/powers/carrot_power_tuning.gd` | Carrot power numbers, in `game/tuning/carrot_power.tres` |
| `Dialogue` / `Conversation` | `game/story/dialogue.gd`, `conversation.gd` | A conversation script (JSON in `game/story/`, e.g. `piggy.json`: Piggy's lines and the player's answers; answered questions drop out, `@pass` ends it) and where we are in it / plays it from the players' input frames (left/right highlight, jump picks or goes on, a short delay per line), so controllers, touch, replays and bots all work. Both pure and unit-tested |
| `Piggy` | `game/objects/piggy.gd` | Story character at the end of Level 1 (`P` in the layout): starts a conversation when a player walks up, and an invisible wall behind her blocks the way until it ends with "let me pass". Only there with the Story setting on. Draws `assets/characters/piggy.png` if present, else placeholder shapes |
| `SpeechBubbles` | `game/ui/speech_bubbles.gd` | On-screen comic bubbles pointing at the speaker, sized to their text; answers can be tapped |
| `Boss` (`Dragon`, `Snowman`, `Gorilla`) / `BossBattle` | `game/objects/boss.gd`, `game/battle/boss_battle.gd` | The bosses at the end of Levels 2 to 4 (`D`, `S`, `G` in the layout): animation, the wall in front and their shots (`BossShot`: `Fireball`, `Snowball`, `Coconut`) / the fight, stepped by `Level` each physics tick: who is in the arena, life meters, carrot throws, shots, defeat. No physics bodies for projectiles |
| `Health`, `ThrownCarrot`, `Fireball`, `BattleTuning` | `game/battle/` | Pure life meter / the arc that always reaches the dragon / the rolling fire to jump over / every fight number, in `game/tuning/dragon_battle.tres` |
| `Ascension` | `game/objects/ascension.gd` | Losing the dragon fight: collapse, angel, float up. Visual only; `PlayerController.die(linger)` hides the player and delays the respawn to match |
| `Clouds` | `game/levels/clouds.gd` | Two parallax layers of procedurally drawn pixel-art clouds drifting left; added to every tile level's sky |
| `GroundSkin`, `LevelArt`, `JungleBackdrop` | `game/levels/` | The painted look of Levels 1 (meadow, `tools/make_meadow.py`) and 4 (jungle, `tools/make_jungle.py`): grass, stones, platforms and plants drawn over the hidden tilemaps; the jungle also has a baked forest picture behind. Kept to a few textures and draw calls for tablets |
| `AsciiLevel` | `game/levels/ascii_level.gd` | Builds the test room's placeholder blocks from text (the test room is a `Level` too) |
| `TuningPanel` | `game/ui/tuning_panel.gd` | In-game sliders for every tuning value, with save back to the `.tres` file |
| `Replay` | `game/replay/replay.gd` | Replay file format (inputs + expected path per player), path comparison, tuning snapshots |
| `ReplayRecorder` | `game/replay/replay_recorder.gd` | Wraps each player's input in a `RecordingInputSource`; C in the test room starts/stops |
| `ReplayRunner` | `game/replay/replay_runner.gd` | Replays a file in its real level with real collision and collects each player's path |

## Decisions

1. **Collision uses Godot's `CharacterBody2D.move_and_slide()`.** Our code owns only the velocity math. Replays therefore match within a small tolerance, not bit for bit. Revisit if replay tests turn flaky.
2. **Tests use GUT** (vendored in `addons/gut`), run headless by `scripts/test.sh` locally and in CI.
3. **Each character has its own tuning file from day one,** so Cindy and Baby Bear can diverge later without code changes.
4. **One autoload so far: `Music`** (`game/audio/music.gd`), so the soundtrack keeps playing across level changes. A player roster autoload will arrive with the level-select menu.
5. **Agent rules are loose for now** (see `AGENTS.md`) and will tighten once the feel is locked.
6. **Players don't collide with each other** (physics layer 2, world on layer 1). Revisit if the twist needs it (bunny stack).
8. **Physics interpolation is on**, so motion is smooth when the display rate differs from the 60 Hz physics rate (browsers, 120 Hz screens). It only affects drawing. Anything that teleports a node must call `reset_physics_interpolation()`.
9. **Level order** lives in `Level.LEVELS`; finishing a level goes to the next one (after the last, back to Level 1). Each level sets its own `sky_color`.
7. **Co-op rules (Pavel's calls):** the level completes when every player is at the door; checkpoints are shared; a player out of camera reach at full zoom-out for 0.5 s becomes a bubble that floats to the leader. The leash uses the project's base viewport (960 x 540), not the window, so the rule is the same on every screen and in replays.

## Testing

- **Unit tests** (`tests/unit/`): movement rules, camera framing, the ASCII level builder, input frame serialization.
- **Replay tests** (`tests/replays/`): every `.json` there becomes a test. The runner replays the recorded inputs in the real level and compares each player's position on every tick against the recording, within 2 px. A failure names the first tick that drifted and any tuning values that changed since recording.
  - Determinism: recording resets players to spawn and holds them still for 10 ticks before capturing, so every replay starts from an identical resting state. A round-trip test (`tests/integration/test_replay_roundtrip.gd`) records a scripted run and replays it; the paths must match within 0.05 px.
  - Approving a feel change: `scripts/rerecord_replays.sh` re-simulates the inputs and overwrites the expected paths; commit the `.json` diff with the change.
  - Tests run with `--fixed-fps 60`, so physics runs as fast as possible rather than in real time.
- **Level checks** (`tests/levels/`): every `level_*.tscn` must have both spawns on solid ground, a checkpoint and exactly one exit, and a simple autopilot (run right, full jump at walls and gaps) must finish it with both Cindy's and Baby Bear's tuning. A tuning change that makes a level impossible fails CI.
- **CI:** GitHub Actions downloads a pinned Godot, imports the project and runs every test headless on each push.

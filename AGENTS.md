# Notes for coding agents

Cindy's Run is a 2-player co-op platformer in Godot 4.7 (GDScript). Read `docs/design.md` and `docs/architecture.md` before larger changes.

## Commands

- Run all tests: `scripts/test.sh` (set `GODOT` to the Godot binary if it is not on your PATH).
- Approve an intended feel change: `scripts/rerecord_replays.sh` (rewrites the expected paths in `tests/replays/`).
- Run the game: open the project in Godot and press F5 (⌘B on macOS), or `$GODOT --path .`

## Conventions

- GDScript with static types everywhere (`var speed: float`, typed function signatures).
- Players never read `Input` directly. All input goes through an `InputSource` that produces one `InputFrame` per physics tick.
- Feel numbers live in `MovementTuning` resources (`game/tuning/*.tres`), never as constants in code.
- Gameplay logic that can be a pure function should be one, with a unit test in `tests/unit/`.
- Keep the Compatibility renderer; the web build depends on it.
- Gameplay shared by levels lives in `Level` (`game/levels/level.gd`); level scenes are data (tilemaps, markers, object instances).
- Level scenes (`game/levels/level_0N.tscn`) are built from `tools/levels/level_0N.txt` by `tools/build_levels.gd`, then may be hand-edited by the human in Godot. Rebuild a level only when asked, and only the ones named: rebuilding overwrites hand edits. Run `python3 tools/check_layouts.py` after editing a layout.

## Rules (loose for now; will tighten once the feel is locked)

- Run `scripts/test.sh` before saying a change is done, and report the result.
- Add or update a unit test when you change `Movement`, `SharedCamera` or `AsciiLevel`.
- Do not change values in `game/tuning/*.tres` unless asked: those are the human's feel decisions.
- Do not run `scripts/rerecord_replays.sh` or edit `tests/replays/*.json` unless asked: a failing replay test means the feel changed, and that is the human's call.
- Do not edit `docs/LEARNINGS.md` unless asked: it is the human's own notes.
- Add a short entry to `docs/DEVLOG.md` at the end of a session: what you were asked, what you did, what broke.

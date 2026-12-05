# DEVLOG

One entry per session: what I asked agents for, what they produced, what broke, what I changed. Newest first.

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

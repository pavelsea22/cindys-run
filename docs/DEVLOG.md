# DEVLOG

One entry per session: what I asked agents for, what they produced, what broke, what I changed. Newest first.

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

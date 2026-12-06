# Cindy's Run — Design Doc (v0.1)

Dec 5, 2026 · Pavel. The working copy lives in a Claude doc; this file is the snapshot checked into the repo.

## Pitch

Cindy's Run is a forgiving, Kirby-feel 2D co-op platformer about Cindy, a small bunny, and her friend Baby Bear, built in Godot for a parent and a 7-year-old to play side by side on one screen. v1 is three complete levels, playable start to finish by both players.

The project has three goals, in priority order: a game that is fun to play together; hands-on practice with agentic development on a non-trivial codebase; and a public repo that shows engineering judgment (tests, CI, a design doc, and an honest log of what agents did).

## Players and modes

The game supports 1 or 2 players, co-op only, on one shared screen. Player 1 is Cindy the bunny; player 2 is Baby Bear. The code treats every player the same from day one, so player 2 is a second instance, not a special case.

- **Co-op:** players help each other reach the exit; no competitive scoring.
- **Shared camera:** frames both players and zooms out as they spread apart, up to a maximum zoom. Past that limit, the player behind becomes a bubble and floats to the other player.
- **Easy mode, per player:** either player can switch it on independently, so a parent on normal and a child on easy share one level. Candidate easy-mode aids: no damage from falls or enemies, a longer coyote time, a slower fall, and a respawn next to the other player instead of at a checkpoint. A second step, **easy + walk** (Dec 6), is for a child who can't yet move and jump at the same time: the character walks on its own, waits at the edge of every pit, and a tap of jump gives a full jump that carries forward (and an air brake lands it on narrow platforms). A test bot that only taps jump finishes every level.
- **Input:** each player is bound to one device (gamepad or a keyboard half). Two gamepads is the main setup.
- **Characters move differently (eventually):** each character has its own tuning file from the start, even while the values are identical.

## Core loop

Run, jump and help each other across a short level, reach the exit together, and move on. A level takes about 3 to 5 minutes for a first-time pair.

1. Pick a level from a simple menu (levels unlock in order).
2. Both players spawn together and move right through hand-built obstacles: gaps, moving platforms, a few simple enemies.
3. A fall or a hit sends that player back to the last checkpoint; the level does not restart.
4. The level ends when both players reach the exit. Checkpoints are shared: either player touching a flag moves both respawn points.
5. Optional pickups (carrots) give a reason to replay, but nothing gates progress on them.

v1 ships with 3 levels that teach, then combine, the mechanics: level 1 is movement only, level 2 adds the twist, level 3 mixes everything.

## Feel

The reference is Kirby: forgiving, a little floaty, never punishing. A 7-year-old should land most jumps on the first try.

- Moderate run speed with fast acceleration, so there is no slide on stopping.
- Variable jump height (hold for higher), a slow fall at the top of the arc, and generous air control.
- Forgiveness built in: coyote time (jump just after leaving a ledge) and jump buffering (press just before landing).
- Every number above is a tunable value in one resource file per character, never a constant buried in code.

Feel is locked by replay tests: a recorded input sequence must produce the same path every run. A change to a feel value breaks a test on purpose and needs a deliberate update.

## Twist (not yet chosen)

The twist should make co-op matter: a moment the two players can only pass together. Decide by the end of week 2, after the movement feels right.

| Candidate | How it plays | Fit with Cindy and Baby Bear | Build cost |
| --- | --- | --- | --- |
| Tether | Players linked by a stretchy rope; one can swing or pull the other | Medium | High (rope physics) |
| Builder / runner | One player places a few temporary blocks for the other to land on | Medium | Medium |
| Bunny stack | Cindy jumps off Baby Bear's head for a boost to high ledges | High | Low |
| Burrow | A bunny digs through soft ground to reach the other side; the other covers the top | High | Medium |
| Carrot power | Shared carrots give a short power (big jump, float) to whoever eats one | High | Low |

Any of these can be cut to one or two levels without breaking the core loop.

**Prototype status (Dec 5):** carrot power is playable in the carrot lab and Level 1 (6 s of 1.8× jump height plus a slow float while holding jump; carrots regrow after 8 s). Next: playtest with Misha, then try bunny stack, then choose.

## Platforms

v1 targets three builds from one Godot project: macOS for development, a browser build on itch.io for sharing, and Android for the Anbernic RG 406V. Windows and Linux builds come nearly free and are optional.

| Target | Why | Extra work |
| --- | --- | --- |
| macOS | Daily development and play | None |
| Web (itch.io) | Anyone can play from a link, including recruiters | Compatibility renderer only; check gamepad support per browser |
| Android (RG 406V) | Couch play on the handheld | JDK, Android SDK and a debug keystore; sideload the APK |
| Windows / Linux | Wider reach | Export templates only |

Three constraints follow from this list:

- **Language:** GDScript, not C#. Godot 4 cannot yet export C# projects to the web ([Godot docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)).
- **Renderer:** Compatibility (WebGL 2) from the start, so the web build looks the same as the desktop build ([Godot docs](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_web.html)).
- **Screen shape:** the RG 406V has a 4-inch 4:3 screen at 960 × 720 and runs Android 13 ([Notebookcheck](https://www.notebookcheck.net/Anbernic-confirms-release-date-specs-and-pricing-for-new-RG406V-retro-gaming-handheld.887853.0.html)). Levels and the camera must work at both 4:3 and 16:9, and text must stay readable on a 4-inch screen.

Two players on the handheld means its built-in controls plus a Bluetooth gamepad. Its USB-C video output could also put the game on a TV. Both need testing once the device arrives.

## v1 scope

The budget is 6 to 8 weeks of a few mornings a week, roughly 60 to 90 hours. v1 is done when all of the following are true:

- [ ] Cindy runs and jumps with Kirby-like feel, tuned and locked by replay tests
- [ ] 2-player same-screen co-op with a zooming camera
- [ ] Easy mode, switchable per player
- [ ] The twist, used in levels 2 and 3
- [ ] 3 levels, a level-select menu, checkpoints and an exit (3 levels, checkpoints and exits done Dec 5; level select still to do)
- [ ] Builds for macOS, web (itch.io) and the RG 406V
- [ ] Public repo with unit and replay tests running headless in CI on every push
- [ ] This design doc, a short write-up, and a DEVLOG with one entry per session: what was delegated to agents, what broke, what changed

Art is placeholder shapes until the feel is locked, then a free asset pack (open question).

## Out of scope for v1

- **Custom level editor:** shelved; levels are built in Godot's own tilemap editor.
- **Beatability bot:** shelved; a strong candidate for v2.
- **Online or split-screen multiplayer:** same-screen only.
- **Competitive modes, scoring and leaderboards.**
- **Story, cutscenes and dialogue.**
- **Original art and music:** placeholder or free packs only.
- **iOS and console builds.**
- **Save slots:** at most, remember which levels are unlocked.

## Open questions

- [ ] Which twist? Decide by end of week 2.
- [x] Camera at maximum zoom: the player left behind becomes a bubble and floats to the leader (decided Dec 5).
- [x] The level ends when both players reach the exit; checkpoints are shared (decided Dec 5).
- [ ] How exactly should Cindy and Baby Bear move differently?
- [x] Art: Kenney's Pixel Platformer (CC0) for the world; Cindy and Baby Bear stay placeholder shapes for now (decided Dec 5). Later that day: sprite sheets drawn with ChatGPT (see `docs/art.md`).
- [ ] Do the RG 406V's built-in controls show up in Godot as a standard gamepad? Test once the device arrives.

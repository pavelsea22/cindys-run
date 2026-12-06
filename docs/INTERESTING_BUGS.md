# Interesting bugs

Bugs worth remembering: what showed up, what caused it, how it was found and fixed, and what it taught. Newest first.

---

## Cindy jitters when she stops (Dec 5, 2026)

**Symptom.** Playing in Safari on a Mac, Cindy's outline jittered briefly every time she stopped running, then settled. Nothing was wrong with her position in the game; it only looked wrong.

**Cause: two clocks.** The game simulates in fixed steps, 60 per second (Godot's physics tick). The browser draws frames on its own clock, at whatever rate and timing it manages (around 54 fps in our test, 90 to 120 fps on fast displays), never exactly in step with the physics. Before drawing a frame, Godot runs however many physics steps are due, and without interpolation the frame shows Cindy wherever the *last finished* step left her.

So the number of steps behind each drawn frame varied:

```
time →        |    |    |    |    |    |    |    |    |    |     physics steps (60/s)
drawn frames  ^     ^     ^     ^     ^    ^     ^     ^    ^     (54/s, uneven)
steps shown   1     1     1     1     2    1     1     1    1 ...
movement     3.2   3.2   3.2   3.2   6.4  3.2  ...  (screen px)
```

With 60 steps and 54 frames a second, about every ninth frame had two steps behind it, so Cindy moved double the distance on that frame. When drawing is faster than physics, the opposite happens: some frames have no new step, so she stands still for a frame and then moves (2.5, 2.5, 0, 2.5, 2.5, 0 px at ~90 fps).

**Why it showed when she stopped.** After Cindy stops, the camera keeps easing toward her for about half a second. That uneven stepping shifted the whole view by uneven amounts each frame, and her thin 1-pixel outline made the unevenness easy to see.

**How it was found.** The first idea was sub-pixel shimmer, but measuring her drawn width frame by frame showed almost nothing. Measuring her on-screen *position* per frame showed the real pattern. Even then, the first position measurement read the game's logical position, which can't show a drawing problem, so it was redone by locating Cindy in the rendered image of each frame.

**Fix.** Godot's physics interpolation (`physics/common/physics_interpolation=true`). Godot keeps the last two physics states and draws each object part of the way between them, according to how much time has passed since the latest step. A frame that lands 40% of the way to the next step draws Cindy 40% of the way along, so movement per frame matches real elapsed time.

Measured from rendered frames while running:

| | Double jumps | Variation in per-frame movement (std-dev) |
| --- | --- | --- |
| Before | about every 6th to 9th frame | 1.16 px |
| After | none | 0.53 px |

**Side effects handled.**
- What you see trails the simulation by up to one step (1/60 s, about 17 ms): unnoticeable in a platformer.
- Teleports must not be smoothed, or Cindy would visibly slide across the level for a frame when she respawns. Respawn, the bubble's start, a player joining and the camera snap all call `reset_physics_interpolation()`.
- Game logic, collisions, tests and replays are unchanged: they still run on the fixed 60 Hz steps. Only drawing changed.

**Lessons.**
- A symptom can have two causes. Fixing the first, measurable one didn't fix what the user saw; ask them to re-test before calling it done.
- Pixel art at non-integer screen scales needs snapping to whole pixels, and then the camera must not creep: anything that eases by sub-pixel amounts will step visibly.
- A fixed timestep is right for gameplay (it's what makes replays deterministic), but it needs interpolation for display whenever the screen's rate differs, which in browsers is always.
- Measure the thing the user sees. The logical position looked perfectly smooth; only the rendered frames showed the stutter.

**Part 2: the flicker was still there.** After the interpolation fix shipped, Pavel still saw the flicker in the browser. Interpolation had fixed real judder while running, but the flicker after stopping had a second cause: **sub-pixel shimmer**. On his Mac each game pixel covers about 2.7 screen pixels. In its last moments of easing, the camera creeps toward Cindy by fractions of a pixel per frame, so her edges and 1-pixel outline round to different screen pixels from frame to frame.

Reproduced at his scale (a 2560 × 1440 window), measuring her drawn body in each rendered frame after she stops mid-level:

| | Width changes while the camera settles | Widths seen |
| --- | --- | --- |
| Interpolation only | 7 | 61 and 62 px |
| Plus pixel snapping | 0 | 62 px |

The fix was Godot's `rendering/2d/snap/snap_2d_transforms_to_pixel=true`, which places every drawn object on whole game pixels, so everything moves together and edges can't round differently. Running stays free of double jumps; per-frame steps become whole pixels (variation 0.80 px vs 0.53 px with interpolation alone and 1.16 px originally).

**Part 3: snapping made the camera's stop feel steppy.** With everything on whole game pixels, the camera's slow exponential ease toward Cindy (the source of the creep) now moved in visible ~2.7-screen-pixel steps at uneven intervals. The real fix was the camera's behavior: a **dead zone**. The camera stays still while the players' center is within 56 × 72 world px of the screen center; past that, it moves exactly with them, so it stops the moment they stop. Measured at Pavel's scale: the scene settles within 2 frames of stopping, versus about a dozen frames of creeping before. As a bonus, a running player sits a little behind center, showing more of what's ahead.

A red herring on the way: the first shimmer measurement stopped Cindy near the start of the level, where the camera is pinned at the level's left edge and can't move, so it showed no shimmer at all. Reproductions have to put the system in the state the user was in.

**Further reading.** Glenn Fiedler, ["Fix Your Timestep!"](https://gafferongames.com/post/fix_your_timestep/), the classic write-up of this problem.

**Commits.** `bcbcc26` (physics interpolation) and the pixel-snapping follow-up.

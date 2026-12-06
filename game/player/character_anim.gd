class_name CharacterAnim
extends RefCounted
## Which sprite-sheet frame to show. Pure, so it is unit tested.
## Sheet layout (tools/make_sprites.py): 0-1 idle, 2-5 run, 6 jump, 7 fall.

const IDLE := [0, 1]
const RUN := [2, 3, 4, 5]
const JUMP := 6
const FALL := 7
const FRAME_COUNT := 8
## Seconds per idle frame (a slow breathing bob).
const IDLE_FRAME_TIME := 0.5
## Run frames advance with distance, so feet keep pace with speed: one frame per this many px.
const RUN_FRAME_DISTANCE := 14.0
## Below this horizontal speed (px/s) on the ground, stand.
const RUN_MIN_SPEED := 10.0
## Within this vertical speed (px/s) around the apex, keep showing the jump frame.
const APEX_BAND := 60.0


## time: seconds the character has been alive; distance: px walked so far (for the run cycle).
static func frame(on_floor: bool, velocity: Vector2, time: float, distance: float) -> int:
	if not on_floor:
		return JUMP if velocity.y < APEX_BAND else FALL
	if absf(velocity.x) >= RUN_MIN_SPEED:
		return RUN[int(distance / RUN_FRAME_DISTANCE) % RUN.size()]
	return IDLE[int(time / IDLE_FRAME_TIME) % IDLE.size()]

class_name OneButtonBot
extends InputSource
## Test helper for the walk assist: never touches a direction, only taps jump (one tick) when
## the character has come to a stop, the way a child waiting at an edge would. If it finishes
## a level, the level is playable with one button.

## Ticks standing still before tapping, like a pause to decide.
const WAIT_TICKS := 12

var player: PlayerController
var _still := 0


func next_frame() -> InputFrame:
	var tap := false
	if player and player.is_on_floor() and absf(player.velocity.x) < 5.0:
		_still += 1
		if _still >= WAIT_TICKS:
			tap = true
			_still = 0
	else:
		_still = 0
	return InputFrame.make(0.0, tap, tap)

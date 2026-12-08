class_name AutoWalk
extends RefCounted
## Easy-mode "walk" assist: turns one button into enough to play. The character walks on its
## own, stops at the edge of a pit (or in front of a snake), and a tap of jump gives a full jump that carries forward.
## Arrow keys still steer (and set the walking direction). Pure, so it is unit tested;
## PlayerController supplies whether there is ground ahead.

## Walking direction kept between ticks: 1 right, -1 left.
var direction := 1


## frame: the player's own input. ground_ahead: is there ground (within a safe drop) just past
## the front of the body. jumping: Movement's state.jumping (rising or falling from a jump).
## brake: falling over a platform and about to drift past its far edge (see PlayerController).
## hold: stand still unless steered (the dragon fight); jump still gives a full jump.
func apply(frame: InputFrame, on_floor: bool, ground_ahead: bool, jumping: bool, brake: bool = false, hold: bool = false) -> InputFrame:
	if absf(frame.move_x) > 0.01:
		direction = 1 if frame.move_x > 0.0 else -1
		return _with_full_jump(frame, frame.move_x, jumping)
	var x := float(direction)
	if hold:
		x = 0.0
	elif on_floor and not ground_ahead and not frame.jump_pressed:
		x = 0.0  # wait at the edge for a jump
	elif brake:
		x = 0.0  # stop drifting and land on the platform below, like a careful player
	return _with_full_jump(frame, x, jumping)


## Horizontal speed to leave the ground with: a jump from a standstill at an edge leaves at
## full running speed, as if the child had run up to it.
static func launch_speed(frame: InputFrame, on_floor: bool, velocity_x: float, run_speed: float) -> float:
	if on_floor and frame.jump_pressed and absf(frame.move_x) > 0.01:
		return signf(frame.move_x) * maxf(absf(velocity_x), run_speed)
	return velocity_x


static func _with_full_jump(frame: InputFrame, x: float, jumping: bool) -> InputFrame:
	# Holding jump is a second thing to coordinate; a tap is enough for a full, floaty jump.
	return InputFrame.make(x, frame.jump_pressed, frame.jump_held or jumping or frame.jump_pressed)

class_name PowerUps
extends RefCounted
## Temporary boosts on top of a character's tuning (carrot power, for now).
## Movement reads these; neutral values change nothing.

## Multiplies jump height (1 = normal).
var jump_height_scale: float = 1.0
## While falling with jump held, fall no faster than this (px/s). 0 = no floating.
var float_fall_speed: float = 0.0


func is_neutral() -> bool:
	return is_equal_approx(jump_height_scale, 1.0) and float_fall_speed <= 0.0


func reset() -> void:
	jump_height_scale = 1.0
	float_fall_speed = 0.0

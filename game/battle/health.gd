class_name Health
extends RefCounted
## A life meter: how much is left out of how much, and a short safe time after each hit.
## Pure, so it is unit-tested.

var maximum := 1
var current := 1
## Seconds left during which hits don't count.
var safe_left := 0.0


static func create(p_maximum: int) -> Health:
	var h := Health.new()
	h.maximum = p_maximum
	h.current = p_maximum
	return h


## Takes one point off, unless still safe from the last hit. Returns whether it counted.
func hit(safe_time: float = 0.0) -> bool:
	if safe_left > 0.0 or current <= 0:
		return false
	current -= 1
	safe_left = safe_time
	return true


func step(dt: float) -> void:
	safe_left = maxf(safe_left - dt, 0.0)


func is_empty() -> bool:
	return current <= 0


func fraction() -> float:
	return float(current) / float(maximum)


func refill() -> void:
	current = maximum
	safe_left = 0.0

class_name InputFrame
extends RefCounted
## One player's input for one physics tick.

## Horizontal direction, -1.0 (left) to 1.0 (right).
var move_x: float = 0.0
## True only on the tick the jump button went down.
var jump_pressed: bool = false
## True on every tick the jump button is down.
var jump_held: bool = false


static func make(p_move_x: float, p_jump_pressed: bool, p_jump_held: bool) -> InputFrame:
	var frame := InputFrame.new()
	frame.move_x = clampf(p_move_x, -1.0, 1.0)
	frame.jump_pressed = p_jump_pressed
	frame.jump_held = p_jump_held
	return frame


func to_dict() -> Dictionary:
	return {"x": move_x, "jp": jump_pressed, "jh": jump_held}


static func from_dict(d: Dictionary) -> InputFrame:
	return make(float(d.get("x", 0.0)), bool(d.get("jp", false)), bool(d.get("jh", false)))

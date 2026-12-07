class_name InputFrame
extends RefCounted
## One player's input for one physics tick.

## Horizontal direction, -1.0 (left) to 1.0 (right).
var move_x: float = 0.0
## True only on the tick the jump button went down.
var jump_pressed: bool = false
## True on every tick the jump button is down.
var jump_held: bool = false
## Vertical direction, -1.0 (up) to 1.0 (down). Movement ignores it; conversations use it
## to pick an answer (W / S, Up / Down, D-pad). W and Up are also jump keys, so a jump
## pressed together with up/down is a step, not a pick.
var move_y: float = 0.0
## True while the throw button is down (carrots, in the dragon fight). Movement ignores it.
var throw_held: bool = false


static func make(p_move_x: float, p_jump_pressed: bool, p_jump_held: bool, p_move_y: float = 0.0, p_throw_held: bool = false) -> InputFrame:
	var frame := InputFrame.new()
	frame.move_x = clampf(p_move_x, -1.0, 1.0)
	frame.move_y = clampf(p_move_y, -1.0, 1.0)
	frame.jump_pressed = p_jump_pressed
	frame.jump_held = p_jump_held
	frame.throw_held = p_throw_held
	return frame


func to_dict() -> Dictionary:
	var d := {"x": move_x, "jp": jump_pressed, "jh": jump_held}
	if move_y != 0.0:
		d["y"] = move_y  # only when used, so replay files stay as they were
	if throw_held:
		d["t"] = true
	return d


static func from_dict(d: Dictionary) -> InputFrame:
	return make(float(d.get("x", 0.0)), bool(d.get("jp", false)), bool(d.get("jh", false)), float(d.get("y", 0.0)), bool(d.get("t", false)))

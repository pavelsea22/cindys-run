class_name PlaceholderLook
extends Node2D
## Draws a character from simple shapes until real art arrives.
## Origin is the center of the hitbox.

var character: CharacterDef
var size := Vector2(24, 28)
## 1 = facing right, -1 = facing left.
var facing := 1:
	set(value):
		facing = value
		queue_redraw()
var easy_mode := false:
	set(value):
		easy_mode = value
		queue_redraw()
## Seconds of carrot power left (0 = none). Glows orange; blinks in the last second.
var power_left := 0.0:
	set(value):
		# Redraw whenever the outline would look different (on/off/blink), not on "big enough"
		# value changes: an approximate comparison once skipped the final change to 0 and left
		# the outline stuck on.
		var was := glow_visible()
		power_left = value
		if glow_visible() != was:
			queue_redraw()
## What the last _draw actually showed (for tests).
var drawn_glow := false
var bubbled := false:
	set(value):
		bubbled = value
		queue_redraw()


## Carrot-power outline: on while powered, blinking during the last second.
func glow_visible() -> bool:
	return power_left > 0.0 and (power_left > 1.0 or int(power_left * 8.0) % 2 == 0)


func _draw() -> void:
	if character == null:
		return
	var half := size / 2.0
	var body := Rect2(-half, size)

	drawn_glow = glow_visible()
	if drawn_glow:
		draw_rect(body.grow(4), Color(1.0, 0.6, 0.1, 0.55))
		draw_rect(body.grow(4), Color(1.0, 0.75, 0.3), false, 2.0)

	if character.ears == CharacterDef.Ears.LONG:
		draw_rect(Rect2(-8, -half.y - 14, 5, 16), character.body_color)
		draw_rect(Rect2(3, -half.y - 14, 5, 16), character.body_color)
		draw_rect(Rect2(-7, -half.y - 12, 3, 12), character.ear_color)
		draw_rect(Rect2(4, -half.y - 12, 3, 12), character.ear_color)
	else:
		draw_circle(Vector2(-8, -half.y), 5.0, character.ear_color)
		draw_circle(Vector2(8, -half.y), 5.0, character.ear_color)

	draw_rect(body, character.body_color)
	draw_rect(body, Color(0, 0, 0, 0.6), false, 1.0)
	# Eye on the facing side.
	draw_circle(Vector2(5 * facing, -half.y + 9), 2.5, Color.BLACK)

	if bubbled:
		draw_circle(Vector2(0, -6), 26.0, Color(0.6, 0.85, 1.0, 0.25))
		draw_arc(Vector2(0, -6), 26.0, 0.0, TAU, 32, Color(0.8, 0.95, 1.0, 0.9), 2.0)
		draw_circle(Vector2(-10, -18), 4.0, Color(1, 1, 1, 0.7))

	if easy_mode:
		# A small green star above the head marks easy mode.
		draw_circle(Vector2(0, -half.y - 22), 4.0, Color(0.3, 0.9, 0.4))

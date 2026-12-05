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


func _draw() -> void:
	if character == null:
		return
	var half := size / 2.0
	var body := Rect2(-half, size)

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

	if easy_mode:
		# A small green star above the head marks easy mode.
		draw_circle(Vector2(0, -half.y - 22), 4.0, Color(0.3, 0.9, 0.4))

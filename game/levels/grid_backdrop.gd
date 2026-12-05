class_name GridBackdrop
extends Node2D
## Faint one-block grid behind a test room, so jump heights and distances can be read in blocks.

var area := Vector2(960, 540)
var tile := 32


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, area), Color(0.12, 0.13, 0.17))
	var line_color := Color(1, 1, 1, 0.05)
	var x := 0
	while x <= area.x:
		draw_line(Vector2(x, 0), Vector2(x, area.y), line_color)
		x += tile
	var y := 0
	while y <= area.y:
		draw_line(Vector2(0, y), Vector2(area.x, y), line_color)
		y += tile

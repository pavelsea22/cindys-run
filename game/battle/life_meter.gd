class_name LifeMeter
extends Node2D
## A small bar above someone's head showing their Health. Origin is the bar's center.

var health: Health
var width := 32.0
var color := Color(0.3, 0.85, 0.35)

var _shown := -1


func _ready() -> void:
	z_index = 10


func _process(_dt: float) -> void:
	if health and health.current != _shown:
		_shown = health.current
		queue_redraw()


func _draw() -> void:
	if health == null:
		return
	var box := Rect2(-width / 2.0, -3, width, 6)
	draw_rect(box.grow(1.5), Color(0.1, 0.1, 0.15, 0.85))
	draw_rect(Rect2(box.position, Vector2(width * health.fraction(), box.size.y)), color)
	# Notches, so each hit is a visible step (when they aren't too close together).
	var step := width / health.maximum
	if step >= 4.0:
		for i in range(1, health.maximum):
			var x := box.position.x + step * i
			draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Color(0.1, 0.1, 0.15, 0.6), 1.0)

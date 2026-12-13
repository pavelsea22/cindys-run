class_name LifeMeter
extends Node2D
## A small bar above someone's head showing their Health. Origin is the bar's center.

var health: Health
var width := 32.0
var color := Color(0.3, 0.85, 0.35)

const BORDER: float = 2.0
const HEIGHT: float = 6.0
const INSET: float = 6.0
var _anchor: Vector2
var _shown: int = -1


func _ready() -> void:
	z_index = 10
	_anchor = position
	process_physics_priority = 100  # Follow the actor and camera after they move.


func _physics_process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	var parent: Node2D = get_parent() as Node2D
	var view: Transform2D = parent.get_global_transform_with_canvas()
	var center: Vector2 = fit_center(view * _anchor, view.get_scale().abs(), width, get_viewport_rect())
	position = view.affine_inverse() * center
	if health and health.current != _shown:
		_shown = health.current
		queue_redraw()


## Include the outline and leave a gap even when the camera zooms.
static func fit_center(anchor: Vector2, zoom: Vector2, bar_width: float, viewport: Rect2) -> Vector2:
	var half: Vector2 = (Vector2(bar_width, HEIGHT) * 0.5 + Vector2.ONE * BORDER) * zoom
	var margin: Vector2 = (half + Vector2.ONE * INSET).min(viewport.size * 0.5)
	return anchor.clamp(viewport.position + margin, viewport.end - margin)


func _draw() -> void:
	if health == null:
		return
	var box: Rect2 = Rect2(-width / 2.0, -HEIGHT / 2.0, width, HEIGHT)
	draw_rect(box.grow(BORDER), Color(0.1, 0.1, 0.15, 0.85))
	draw_rect(Rect2(box.position, Vector2(width * health.fraction(), box.size.y)), color)
	# Notches, so each hit is a visible step (when they aren't too close together).
	var step := width / health.maximum
	if step >= 4.0:
		for i in range(1, health.maximum):
			var x := box.position.x + step * i
			draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Color(0.1, 0.1, 0.15, 0.6), 1.0)

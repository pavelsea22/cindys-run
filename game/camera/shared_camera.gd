class_name SharedCamera
extends Camera2D
## Frames every target on one screen, zooming out as they spread apart.

var targets: Array[Node2D] = []
## Space kept around the players, in world pixels.
var margin := Vector2(160, 120)
## Furthest zoom-out (Godot zoom: below 1 shows more of the world).
var min_zoom := 0.6
## Normal zoom when players are close together.
var max_zoom := 1.0
## Higher = snappier camera.
var follow_speed := 6.0
## Multiplies both zoom limits: 1 on a computer, larger on phones so everything is bigger.
var zoom_scale := 1.0


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


## Pure framing math: where to center and how far to zoom so every point fits.
## Returns {"center": Vector2, "zoom": float}.
static func frame(points: PackedVector2Array, viewport_size: Vector2, p_margin: Vector2, p_min_zoom: float, p_max_zoom: float) -> Dictionary:
	if points.is_empty():
		return {"center": Vector2.ZERO, "zoom": p_max_zoom}
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	box = box.grow_individual(p_margin.x, p_margin.y, p_margin.x, p_margin.y)
	var zoom := minf(viewport_size.x / box.size.x, viewport_size.y / box.size.y)
	return {"center": box.get_center(), "zoom": clampf(zoom, p_min_zoom, p_max_zoom)}


## Largest distance between two players that still fits on screen at full zoom-out, for the
## project's base viewport size (not the window), so the rule is the same on every screen.
static func max_spread(base_viewport: Vector2, p_margin: Vector2, p_min_zoom: float) -> Vector2:
	return Vector2(base_viewport.x / p_min_zoom - 2.0 * p_margin.x, base_viewport.y / p_min_zoom - 2.0 * p_margin.y)


static func base_viewport() -> Vector2:
	return Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width", 960),
		ProjectSettings.get_setting("display/window/size/viewport_height", 540))


func set_level_bounds(bounds: Rect2) -> void:
	limit_left = int(bounds.position.x)
	limit_top = int(bounds.position.y)
	limit_right = int(bounds.end.x)
	limit_bottom = int(bounds.end.y)


func snap() -> void:
	var f := _target_frame()
	global_position = f.center
	zoom = Vector2.ONE * f.zoom
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if targets.is_empty():
		return
	var f := _target_frame()
	var t := 1.0 - exp(-follow_speed * dt)
	global_position = global_position.lerp(f.center, t)
	zoom = zoom.lerp(Vector2.ONE * f.zoom, t)


func _target_frame() -> Dictionary:
	var points := PackedVector2Array()
	for target in targets:
		if not is_instance_valid(target):
			continue
		if target.has_method("is_bubbled") and target.is_bubbled():
			continue  # a bubble is on its way back; frame the players still playing
		points.append(target.global_position)
	return frame(points, get_viewport_rect().size, margin, min_zoom * zoom_scale, max_zoom * zoom_scale)

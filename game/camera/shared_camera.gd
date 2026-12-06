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
## Zoom changes (players spreading apart) ease in; higher = snappier.
var follow_speed := 6.0
## The camera doesn't move while the players' center stays within this distance of the
## screen center (world px). Past it, the camera moves exactly with them, so it stops the
## moment they stop: no slow drift that snapping turns into stutter.
var dead_zone := Vector2(56, 72)
## Fastest the camera may move (px/s), so big jumps (respawning) scroll instead of cutting.
var max_speed := 1500.0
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
	zoom = Vector2.ONE * f.zoom
	global_position = clamp_to_limits(f.center)
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if targets.is_empty():
		return
	var f := _target_frame()
	var t := 1.0 - exp(-follow_speed * dt)
	zoom = zoom.lerp(Vector2.ONE * f.zoom, t)
	var goal := SharedCamera.dead_zone_goal(global_position, f.center, dead_zone)
	goal = clamp_to_limits(goal)
	global_position = global_position.move_toward(goal, max_speed * dt)


## Where the camera should be: unchanged while `target` is inside the dead zone around
## `camera`, otherwise just far enough to put `target` back on the zone's edge.
static func dead_zone_goal(camera: Vector2, target: Vector2, zone: Vector2) -> Vector2:
	var goal := camera
	var d := target - camera
	if absf(d.x) > zone.x:
		goal.x = target.x - signf(d.x) * zone.x
	if absf(d.y) > zone.y:
		goal.y = target.y - signf(d.y) * zone.y
	return goal


## Keeps the camera center where the view fits inside the level, so it never drifts into
## the area beyond the limits (it would then lag when the players turn around).
func clamp_to_limits(center: Vector2) -> Vector2:
	var half := get_viewport_rect().size / (2.0 * zoom)
	var lo := Vector2(limit_left, limit_top) + half
	var hi := Vector2(limit_right, limit_bottom) - half
	return Vector2(
		clampf(center.x, lo.x, maxf(lo.x, hi.x)) if hi.x >= lo.x else (limit_left + limit_right) / 2.0,
		clampf(center.y, lo.y, maxf(lo.y, hi.y)) if hi.y >= lo.y else (limit_top + limit_bottom) / 2.0)


func _target_frame() -> Dictionary:
	var points := PackedVector2Array()
	for target in targets:
		if not is_instance_valid(target):
			continue
		if target.has_method("is_bubbled") and target.is_bubbled():
			continue  # a bubble is on its way back; frame the players still playing
		points.append(target.global_position)
	return frame(points, get_viewport_rect().size, margin, min_zoom * zoom_scale, max_zoom * zoom_scale)

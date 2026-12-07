@tool
class_name Piggy
extends Node2D
## Piggy stands in the way near the end of Level 1 and warns about the Monster ahead.
## Walking up to her starts a conversation (Level runs it); until it ends with "let me pass",
## an invisible wall just behind her stops anyone going on. Place with origin on the floor.
## Only there when the Story setting is on (GameSettings.story).
##
## Art: draws assets/characters/piggy.png if it exists (feet at the bottom center, facing
## left), otherwise placeholder shapes.

const GROUP := "piggies"
const DIALOGUE_PATH := "res://game/story/piggy.json"
const SPRITE_PATH := "res://assets/characters/piggy.png"
## Players this close on her left start the talk (from the wall back).
const TRIGGER_WIDTH := 100.0
## The wall: just behind her, and taller than any jump (carrot power included).
const WALL_X := 22.0
const WALL_HEIGHT := 480.0
## Where speech bubbles point, above her head.
const HEAD := Vector2(-8, -38)

const PINK := Color(1.0, 0.72, 0.78)
const DARK_PINK := Color(0.88, 0.47, 0.58)
const SNOUT := Color(1.0, 0.82, 0.86)
const INK := Color(0.2, 0.12, 0.16)

## False when the Story setting is off: hidden, and no wall.
var enabled := true
## True once she has let the players by.
var passed := false
var _trigger: Area2D
var _wall_shape: CollisionShape2D
var _sprite: Texture2D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if ResourceLoader.exists(SPRITE_PATH):
		_sprite = load(SPRITE_PATH) as Texture2D
	if Engine.is_editor_hint():
		return
	_trigger = Area2D.new()
	_trigger.collision_layer = 0
	_trigger.collision_mask = PlayerController.PLAYER_LAYER
	_trigger.monitorable = false
	var area := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TRIGGER_WIDTH, 64)
	area.shape = rect
	area.position = Vector2(WALL_X - TRIGGER_WIDTH / 2.0, -32)
	_trigger.add_child(area)
	add_child(_trigger)

	var wall := StaticBody2D.new()
	wall.collision_layer = PlayerController.WORLD_LAYER
	wall.collision_mask = 0
	_wall_shape = CollisionShape2D.new()
	var wall_rect := RectangleShape2D.new()
	wall_rect.size = Vector2(8, WALL_HEIGHT)
	_wall_shape.shape = wall_rect
	_wall_shape.position = Vector2(WALL_X + 4, -WALL_HEIGHT / 2.0)
	wall.add_child(_wall_shape)
	add_child(wall)
	_apply()


func set_enabled(on: bool) -> void:
	enabled = on
	_apply()


## Ends the conversation the good way: the wall goes, players walk on by.
func let_pass() -> void:
	passed = true
	_apply()


## Does this player start the talk by standing here?
func touching(p: PlayerController) -> bool:
	return enabled and not passed and _trigger != null and _trigger.overlaps_body(p)


func is_blocking() -> bool:
	return enabled and not passed


func _apply() -> void:
	visible = enabled
	if _wall_shape:
		_wall_shape.set_deferred("disabled", not is_blocking())


func _draw() -> void:
	if _sprite:
		var s := _sprite.get_size()
		draw_texture(_sprite, Vector2(-s.x / 2.0, -s.y))
		return
	# Placeholder pig, facing left (toward whoever comes along).
	for x in [-10.0, -4.0, 8.0, 14.0]:
		draw_rect(Rect2(x - 2.5, -8, 5, 8), DARK_PINK)  # legs
	_ellipse(Vector2(3, -16), Vector2(17, 11), PINK)  # body
	draw_arc(Vector2(22, -21), 3.5, -PI * 0.5, PI * 1.2, 8, DARK_PINK, 1.5)  # curly tail
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -29), Vector2(-9, -35), Vector2(-8, -26)]), DARK_PINK)  # ears
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -28), Vector2(-2, -34), Vector2(0, -25)]), DARK_PINK)
	draw_circle(Vector2(-10, -20), 10, PINK)  # head
	_ellipse(Vector2(-19, -18), Vector2(5, 4), SNOUT)  # snout
	draw_circle(Vector2(-21, -18), 1.1, DARK_PINK)
	draw_circle(Vector2(-17.5, -18), 1.1, DARK_PINK)
	draw_circle(Vector2(-13, -23), 1.6, INK)  # eye
	draw_circle(Vector2(-6, -17), 2.2, Color(1.0, 0.55, 0.6, 0.6))  # cheek


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)

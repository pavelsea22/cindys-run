@tool
class_name Dragon
extends Node2D
## The boss at the end of Level 2. He faces left, toward the players, and stands in the way:
## an invisible wall keeps anyone from getting past until he is beaten, when he flies off and
## the grand door behind him appears.
## Standing within `arena_length` of his front starts the fight (DragonBattle runs it).
## Place with origin on the floor.
##
## Art: assets/characters/dragon.png, a 4 x 4 grid made by tools/make_dragon.py.

const GROUP := "dragons"
const SPRITE_PATH := "res://assets/characters/dragon.png"
const CELL := Vector2(260, 220)
const SPRITE_SCALE := 0.62
enum Row { IDLE, FIRE, FLY, HURT }
## Local x of the wall, just in front of his snout, and where fire comes out.
const FRONT_X := -64.0
const MOUTH := Vector2(-64, -60)
## Where carrots land: his chest.
const TARGET := Vector2(-30, -50)
const WALL_HEIGHT := 480.0
const HURT_SECONDS := 0.2
const BREATHE_SECONDS := 0.35
const STUNNED_SECONDS := 1.5
const FLY_SECONDS := 2.5

## How far in front of him the fight starts.
@export var arena_length := 384.0

var health: Health
var defeated := false
var _wall_shape: CollisionShape2D
var _sprite: Texture2D
var _meter: LifeMeter
var _time := 0.0
## Time until the next fireball.
var _fire_in := 0.0
var _breathing := 0.0
var _hurt := 0.0
var _defeated_for := 0.0
var _floor_position := Vector2.ZERO
var _tuning: BattleTuning


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite = load(SPRITE_PATH) as Texture2D
	if Engine.is_editor_hint():
		return
	_floor_position = position
	var wall := StaticBody2D.new()
	wall.collision_layer = PlayerController.WORLD_LAYER
	wall.collision_mask = 0
	_wall_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, WALL_HEIGHT)
	_wall_shape.shape = rect
	_wall_shape.position = Vector2(FRONT_X + 4, -WALL_HEIGHT / 2.0)
	wall.add_child(_wall_shape)
	add_child(wall)


func setup(tuning: BattleTuning) -> void:
	_tuning = tuning
	health = Health.create(tuning.dragon_health)
	_fire_in = tuning.fire_interval
	_meter = LifeMeter.new()
	_meter.health = health
	_meter.width = 100.0
	_meter.color = Color(0.9, 0.25, 0.25)
	_meter.position = Vector2(0, -132)
	_meter.visible = false
	add_child(_meter)


## Is this world position inside the fight?
func in_arena(at: Vector2) -> bool:
	var dx := at.x - (global_position.x + FRONT_X)
	return not defeated and dx <= 0.0 and dx >= -arena_length


## One physics tick of the dragon. `fighting`: someone is in the arena.
## Returns true on the tick a fireball should come out.
func step(dt: float, fighting: bool) -> bool:
	_time += dt
	_hurt = maxf(_hurt - dt, 0.0)
	_breathing = maxf(_breathing - dt, 0.0)
	var fire := false
	if defeated:
		_defeated_for += dt
		var flying := _defeated_for - STUNNED_SECONDS
		if flying > 0.0:
			# The way opens as he takes off, by which time the grand door is open too.
			_wall_shape.set_deferred("disabled", true)
			position = _floor_position + Vector2(60, -150) * flying
			modulate.a = clampf((FLY_SECONDS - flying) / 0.6, 0.0, 1.0)
			visible = flying < FLY_SECONDS
	elif not fighting:
		_fire_in = _tuning.fire_interval
	else:
		_fire_in -= dt
		if _fire_in <= 0.0:
			_fire_in = _tuning.fire_interval
			_breathing = BREATHE_SECONDS
			fire = true
	_meter.visible = fighting and not defeated
	queue_redraw()
	return fire


## A carrot arrived.
func take_hit() -> void:
	if defeated or not health.hit():
		return
	_hurt = HURT_SECONDS
	if health.is_empty():
		defeated = true


## Which frame of the sheet to show: (column, Row).
func frame() -> Vector2i:
	if defeated:
		if _defeated_for < STUNNED_SECONDS:
			return Vector2i(1, Row.HURT)
		return Vector2i(int(_time * 8.0) % 4, Row.FLY)
	if _breathing > 0.0:
		return Vector2i(3, Row.FIRE)
	if _tuning and _fire_in < _tuning.fire_windup:
		# The warning: mouth opens, then a little flame.
		var done := 1.0 - _fire_in / _tuning.fire_windup
		return Vector2i(clampi(int(done * 3.0), 0, 2), Row.FIRE)
	if _hurt > 0.0:
		return Vector2i(0, Row.HURT)
	return Vector2i(int(_time / 0.25) % 4, Row.IDLE)


func _draw() -> void:
	if _sprite == null:
		return
	var f := frame()
	var size := CELL * SPRITE_SCALE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))  # the sheet faces right; he faces left
	draw_texture_rect_region(_sprite, Rect2(-size.x / 2.0, -size.y, size.x, size.y),
			Rect2(Vector2(f) * CELL, CELL))
	draw_set_transform(Vector2.ZERO)

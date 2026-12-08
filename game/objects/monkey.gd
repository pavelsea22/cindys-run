@tool
class_name Monkey
extends Node2D
## A monkey on a branch, throwing coconuts at whoever comes into range. It can't be touched or
## beaten. Place with origin at the bottom middle of the branch, up in the air; `perch_height`
## is how far below the floor is (the trunk reaches down to it).
##
## Art: assets/characters/monkey.png, made by tools/make_monkey.py.

const GROUP := "monkeys"
const SPRITE_PATH := "res://assets/characters/monkey.png"
const TUNING_PATH := "res://game/tuning/monkey.tres"
const CELL := Vector2(260, 250)
## The middle of the branch's bottom edge in a cell.
const FOOT := Vector2(118, 250)
const SPRITE_SCALE := 0.33
enum Row { IDLE, THROW }
## Where the coconut leaves from, facing right.
const HAND := Vector2(30, -34)
const FOLLOW_THROUGH_SECONDS := 0.45

@export var perch_height := 128.0

var tuning: MonkeyTuning
## -1 = facing left, 1 = facing right.
var facing := -1
var _sprite: Texture2D
var _time := 0.0
## Time until the next throw (counts down only with someone in range).
var _throw_in := 0.0
var _thrown := 0.0
var _aiming := false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite = load(SPRITE_PATH) as Texture2D
	tuning = load(TUNING_PATH) as MonkeyTuning
	_time = fmod(position.x * 0.017, 1.0)


## Can it throw at a player centered here?
func can_reach(player_center: Vector2) -> bool:
	var to := player_center - global_position
	return absf(to.x) <= tuning.throw_range and to.y > -64.0 and to.y < perch_height + 96.0


## One physics tick. `target`: who to throw at, or null. Returns the coconut, on the tick it is thrown.
func step(dt: float, target: PlayerController) -> Coconut:
	_time += dt
	_thrown = maxf(_thrown - dt, 0.0)
	queue_redraw()
	if target == null:
		_aiming = false
		return null
	if not _aiming:
		_aiming = true
		_throw_in = tuning.windup + 0.3  # always a warning first
	facing = 1 if target.global_position.x > global_position.x else -1
	_throw_in -= dt
	if _throw_in > 0.0:
		return null
	_throw_in = tuning.interval
	_thrown = FOLLOW_THROUGH_SECONDS
	var floor_y := target.last_floor_feet.y
	var spot := Vector2(target.global_position.x, floor_y - PlayerController.HITBOX.y / 2.0)
	return Coconut.lob(global_position + Vector2(HAND.x * facing, HAND.y), spot, tuning.flight_seconds, floor_y)


## Which frame of the sheet to show: (column, Row).
func frame() -> Vector2i:
	if _thrown > 0.0:
		return Vector2i(4 + mini(int((1.0 - _thrown / FOLLOW_THROUGH_SECONDS) * 3.0), 2), Row.THROW)
	if _aiming and _throw_in < tuning.windup:
		var done := 1.0 - _throw_in / tuning.windup
		return Vector2i(1 + mini(int(done * 3.0), 2), Row.THROW)  # picks it up, lifts it
	return Vector2i(int(_time / 0.4) % 3, Row.IDLE)


func _draw() -> void:
	if _sprite == null:
		return
	# The tree it sits in: a trunk behind the tail end of the branch, down to the floor.
	var x := -facing * 22.0
	draw_rect(Rect2(x - 7, -14, 14, perch_height + 14), Color(0.42, 0.27, 0.16))
	draw_rect(Rect2(x - 7, -14, 4, perch_height + 14), Color(0.33, 0.2, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))  # the sheet faces right
	draw_texture_rect_region(_sprite, Rect2(-FOOT * SPRITE_SCALE, CELL * SPRITE_SCALE),
			Rect2(Vector2(frame()) * CELL, CELL))
	draw_set_transform(Vector2.ZERO)

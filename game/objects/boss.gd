@tool
class_name Boss
extends Node2D
## A boss at the end of a level (Dragon, Snowman). It faces left, toward the players, and stands
## in the way: an invisible wall keeps anyone from getting past until it is beaten, when the
## grand door behind it appears. Standing within `arena_length` of its front starts the fight
## (BossBattle runs it). Place with origin on the floor.
##
## Subclasses set the sizes in _init() and provide the art, the shots and what happens when beaten.

const GROUP := "bosses"
const WALL_HEIGHT := 480.0
const HURT_SECONDS := 0.2
const ATTACK_SECONDS := 0.35

## How far in front of it the fight starts.
@export var arena_length := 384.0

## Local x of the wall, just in front of it.
var front_x := -64.0
## Where carrots land, from the origin.
var target_offset := Vector2(-30, -50)
var meter_height := 132.0
var tuning_path := ""
var beaten_message := ""

var health: Health
var defeated := false
var _wall_shape: CollisionShape2D
var _sprite: Texture2D
var _meter: LifeMeter
var _time := 0.0
## Time until the next shot.
var _attack_in := 0.0
## Time left showing the follow-through of a shot.
var _attacking := 0.0
var _hurt := 0.0
var _defeated_for := 0.0
var _floor_position := Vector2.ZERO
var _tuning: BattleTuning


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	_wall_shape.position = Vector2(front_x + 4, -WALL_HEIGHT / 2.0)
	wall.add_child(_wall_shape)
	add_child(wall)


func setup(tuning: BattleTuning) -> void:
	_tuning = tuning
	health = Health.create(tuning.boss_health)
	_attack_in = tuning.attack_interval
	_meter = LifeMeter.new()
	_meter.health = health
	_meter.width = 100.0
	_meter.color = Color(0.9, 0.25, 0.25)
	_meter.position = Vector2(0, -meter_height)
	_meter.visible = false
	add_child(_meter)


## Is this world position inside the fight?
func in_arena(at: Vector2) -> bool:
	var dx := at.x - (global_position.x + front_x)
	return not defeated and dx <= 0.0 and dx >= -arena_length


func floor_y() -> float:
	return global_position.y


## Where carrots are heading.
func target() -> Vector2:
	return global_position + target_offset


## One physics tick. `fighting`: someone is in the arena.
## Returns true on the tick a shot should come out.
func step(dt: float, fighting: bool) -> bool:
	_time += dt
	_hurt = maxf(_hurt - dt, 0.0)
	_attacking = maxf(_attacking - dt, 0.0)
	var attack_now := false
	if defeated:
		_defeated_for += dt
		_leave(dt)
	elif not fighting:
		_move(dt, false)
		_attack_in = _tuning.attack_interval
	else:
		_move(dt, true)
		_attack_in -= dt
		if _attack_in <= 0.0:
			_attack_in = _tuning.attack_interval
			_attacking = ATTACK_SECONDS
			attack_now = true
	_meter.visible = fighting and not defeated
	queue_redraw()
	return attack_now


## A carrot arrived.
func take_hit() -> void:
	if defeated or not health.hit():
		return
	_hurt = HURT_SECONDS
	if health.is_empty():
		defeated = true


## Lets the players past.
func open_the_way() -> void:
	_wall_shape.set_deferred("disabled", true)


## How far through the warning before a shot, 0 to 1; below zero when not warning yet.
func windup() -> float:
	if _tuning == null or _attack_in >= _tuning.attack_windup:
		return -1.0
	return 1.0 - _attack_in / _tuning.attack_windup


# --- For subclasses ---------------------------------------------------------------------------

## The shot to send at `at`, a player `height` pixels above the floor. null: nothing.
func make_shot(_at: PlayerController, _height: float) -> BossShot:
	return null


## A player jumped. Returns true if the boss reacts (and wants to hear their height).
func react_to_jump(_rng: RandomNumberGenerator) -> bool:
	return false


func is_flying() -> bool:
	return false


func follow(_height: float) -> void:
	pass


func _move(_dt: float, _fighting: bool) -> void:
	pass


## Each tick after being beaten.
func _leave(_dt: float) -> void:
	open_the_way()

@tool
class_name Dragon
extends Boss
## The boss at the end of Level 2: breathes fire, and flies off when beaten.
## During the fight he sometimes takes off after a jump and follows the jumper's height.
##
## Art: assets/characters/dragon.png, a 4 x 4 grid made by tools/make_dragon.py.

const SPRITE_PATH := "res://assets/characters/dragon.png"
const CELL := Vector2(260, 220)
const SPRITE_SCALE := 0.62
enum Row { IDLE, FIRE, FLY, HURT }
## Local x of the wall, just in front of his snout, and where fire comes out.
const FRONT_X := -64.0
const MOUTH := Vector2(-64, -60)
const FLY_MOUTH := Vector2(-62, -52)
## Where carrots land: his chest.
const TARGET := Vector2(-30, -50)
const STUNNED_SECONDS := 1.5
const FLY_SECONDS := 2.5

var _flame: Texture2D
## Seconds of flight left (0 = on the ground or on the way down), and until he may fly again.
var _fly_left := 0.0
var _rest_left := 0.0
## How high above the floor the one he is following is.
var _follow_height := 0.0


func _init() -> void:
	front_x = FRONT_X
	target_offset = TARGET
	tuning_path = "res://game/tuning/dragon_battle.tres"
	beaten_message = "The dragon flies away!"


func _ready() -> void:
	super()
	_sprite = load(SPRITE_PATH) as Texture2D
	_flame = load(Fireball.TEXTURE_PATH) as Texture2D


## How high above the floor he is.
func altitude() -> float:
	return _floor_position.y - position.y


func floor_y() -> float:
	return global_position.y + altitude()


func is_flying() -> bool:
	return _fly_left > 0.0


## Where fire comes out right now.
func mouth() -> Vector2:
	return global_position + (FLY_MOUTH if is_flying() else MOUTH)


func make_shot(_at: PlayerController, height: float) -> BossShot:
	var fire := Fireball.new()
	fire.speed = _tuning.shot_speed
	fire.position = mouth()
	fire.target_y = floor_y() - Fireball.ROLL_HEIGHT
	if is_flying():
		# Aimed at the jumper's height, but never so low that standing still isn't safe.
		fire.target_y = floor_y() - Fireball.air_height(height)
	return fire


func react_to_jump(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < _tuning.fly_chance and take_off()


## Takes off, if he is able to. Returns whether he did.
func take_off() -> bool:
	if defeated or is_flying() or _rest_left > 0.0 or altitude() > 0.5:
		return false
	_fly_left = _tuning.fly_seconds
	_attack_in = maxf(_attack_in, _tuning.attack_windup)  # always a warning before fire
	return true


## The height of the jumper to match while flying.
func follow(height: float) -> void:
	_follow_height = height


func take_hit() -> void:
	super()
	if defeated:
		_fly_left = 0.0


func _move(dt: float, fighting: bool) -> void:
	_rest_left = maxf(_rest_left - dt, 0.0)
	if _fly_left > 0.0:
		_fly_left = maxf(_fly_left - dt, 0.0) if fighting else 0.0
		if _fly_left == 0.0:
			_rest_left = _tuning.fly_rest
			_attack_in = maxf(_attack_in, _tuning.attack_windup)
	var goal := 0.0
	if is_flying():
		goal = clampf(_follow_height, _tuning.fly_min_height, _tuning.fly_max_height)
	position.y = _floor_position.y - move_toward(altitude(), goal, _tuning.fly_speed * dt)


func _leave(dt: float) -> void:
	var flying := _defeated_for - STUNNED_SECONDS
	if flying <= 0.0:
		# Beaten in the air: drop to the floor first.
		position.y = move_toward(position.y, _floor_position.y, 240.0 * dt)
	else:
		# The way opens as he takes off, by which time the grand door is open too.
		open_the_way()
		position = _floor_position + Vector2(60, -150) * flying
		modulate.a = clampf((FLY_SECONDS - flying) / 0.6, 0.0, 1.0)
		visible = flying < FLY_SECONDS


## Which frame of the sheet to show: (column, Row).
func frame() -> Vector2i:
	if defeated:
		if _defeated_for < STUNNED_SECONDS:
			return Vector2i(1, Row.HURT)
		return Vector2i(int(_time * 8.0) % 4, Row.FLY)
	if altitude() > 0.5:
		return Vector2i(int(_time * 8.0) % 4, Row.FLY)
	if _attacking > 0.0:
		return Vector2i(3, Row.FIRE)
	var done := windup()
	if done >= 0.0:
		# The warning: mouth opens, then a little flame.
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
	# In the air there are no mouth-open frames, so the warning is a flame growing there.
	var done := windup()
	if is_flying() and not defeated and done >= 0.0:
		var flame := Fireball.CELL * Fireball.SPRITE_SCALE * (0.4 + 0.6 * done)
		draw_set_transform(FLY_MOUTH, 0.0, Vector2(-1, 1))
		draw_texture_rect_region(_flame, Rect2(-flame / 2.0, flame), Rect2(Vector2.ZERO, Fireball.CELL))
		draw_set_transform(Vector2.ZERO)

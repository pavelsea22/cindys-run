@tool
class_name Gorilla
extends Boss
## The boss at the end of Level 4, the jungle. He beats his chest when someone arrives, then
## throws coconuts, taking turns between a high lob (step aside) and a low roll (jump).
## The one-button walk assist only ever gets the low one. Beaten, he roars and leaps away.
##
## Art: assets/characters/gorilla.png, made by tools/make_gorilla.py.

const SPRITE_PATH := "res://assets/characters/gorilla.png"
const CELL := Vector2(230, 172)
const SPRITE_SCALE := 0.95
enum Row { IDLE, ROAR, BEAT, THROW }
const FRONT_X := -72.0
## Where carrots land, and where his coconuts leave from.
const TARGET := Vector2(-20, -65)
const HAND := Vector2(-62, -88)
const BEAT_SECONDS := 1.2
const HURT_TINT := Color(1.0, 0.55, 0.55)
const STUNNED_SECONDS := 1.4
const LEAP_SECONDS := 1.4

var _beating := 0.0
var _was_fighting := false
var _throws := 0


func _init() -> void:
	front_x = FRONT_X
	target_offset = TARGET
	meter_height = 168.0
	tuning_path = "res://game/tuning/gorilla_battle.tres"
	beaten_message = "The gorilla runs away!"


func _ready() -> void:
	super()
	_sprite = load(SPRITE_PATH) as Texture2D


func make_shot(at: PlayerController, _height: float) -> BossShot:
	var from := global_position + HAND
	_throws += 1
	if at.assists.walks() or _throws % 2 == 0:
		return Coconut.roll(from, _tuning.shot_speed, floor_y())
	var spot := Vector2(at.global_position.x, floor_y() - PlayerController.HITBOX.y / 2.0)
	return Coconut.lob(from, spot, _tuning.lob_seconds, floor_y())


func _move(dt: float, fighting: bool) -> void:
	if fighting and not _was_fighting:
		_beating = BEAT_SECONDS
	_was_fighting = fighting
	_beating = maxf(_beating - dt, 0.0)
	modulate = HURT_TINT if _hurt > 0.0 else Color.WHITE


func _leave(_dt: float) -> void:
	var leaping := _defeated_for - STUNNED_SECONDS
	if leaping <= 0.0:
		modulate = Color.WHITE
		return
	open_the_way()
	# Up and away into the trees.
	position = _floor_position + Vector2(170.0 * leaping, -420.0 * leaping + 140.0 * leaping * leaping)
	modulate.a = clampf((LEAP_SECONDS - leaping) / 0.5, 0.0, 1.0)
	visible = leaping < LEAP_SECONDS


## Which frame of the sheet to show: (column, Row).
func frame() -> Vector2i:
	if defeated:
		if _defeated_for < STUNNED_SECONDS:
			return Vector2i(2 + int(_defeated_for * 8.0) % 2, Row.ROAR)
		return Vector2i(7, Row.THROW)
	if _attacking > 0.0:
		return Vector2i(7 + mini(int((1.0 - _attacking / ATTACK_SECONDS) * 3.0), 2), Row.THROW)
	var done := windup()
	if done >= 0.0:
		# The warning: picks up the coconut and winds back.
		return Vector2i(mini(int(done * 7.0), 6), Row.THROW)
	if _beating > 0.0:
		return Vector2i(1 + int(_beating * 10.0) % 5, Row.BEAT)
	return Vector2i(int(_time / 0.3) % 4, Row.IDLE)


func _draw() -> void:
	if _sprite == null:
		return
	var size := CELL * SPRITE_SCALE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))  # the sheet faces right; he faces left
	draw_texture_rect_region(_sprite, Rect2(-size.x / 2.0, -size.y, size.x, size.y),
			Rect2(Vector2(frame()) * CELL, CELL))
	draw_set_transform(Vector2.ZERO)

@tool
class_name Snowman
extends Boss
## The Evil Snowman, boss at the end of Level 3: throws snowballs, and melts when beaten.
##
## Art: assets/characters/snowman.png, a 6 x 4 grid made by tools/make_snowman.py.

const SPRITE_PATH := "res://assets/characters/snowman.png"
const CELL := Vector2(250, 215)
const SPRITE_SCALE := 0.6
enum Row { IDLE, THROW, HIT, MELT }
const MELT_FRAMES := 4
const FRONT_X := -52.0
## Where carrots land, and where his snowballs leave from.
const TARGET := Vector2(-12, -55)
const HAND := Vector2(-40, -72)
const STUNNED_SECONDS := 0.8
const MELT_SECONDS := 1.4


func _init() -> void:
	front_x = FRONT_X
	target_offset = TARGET
	meter_height = 140.0
	tuning_path = "res://game/tuning/snowman_battle.tres"
	beaten_message = "The snowman melts!"


func _ready() -> void:
	super()
	_sprite = load(SPRITE_PATH) as Texture2D


func make_shot(at: PlayerController, _height: float) -> BossShot:
	var from := global_position + HAND
	if at.assists.walks():
		return Snowball.skim(from, _tuning.shot_speed, floor_y())
	var spot := Vector2(at.global_position.x, floor_y() - PlayerController.HITBOX.y / 2.0)
	return Snowball.lob(from, spot, _tuning.lob_seconds, floor_y())


func _leave(_dt: float) -> void:
	# The way opens once he is a puddle; the puddle stays.
	if _defeated_for >= STUNNED_SECONDS + MELT_SECONDS:
		open_the_way()


## Which frame of the sheet to show: (column, Row).
func frame() -> Vector2i:
	if defeated:
		var melted := (_defeated_for - STUNNED_SECONDS) / MELT_SECONDS
		if melted < 0.0:
			return Vector2i(1, Row.HIT)
		return Vector2i(mini(int(melted * MELT_FRAMES), MELT_FRAMES - 1), Row.MELT)
	if _attacking > 0.0:
		return Vector2i(3 + mini(int((1.0 - _attacking / ATTACK_SECONDS) * 3.0), 2), Row.THROW)
	var done := windup()
	if done >= 0.0:
		# The warning: he raises a snowball and winds back.
		return Vector2i(clampi(int(done * 3.0), 0, 2), Row.THROW)
	if _hurt > 0.0:
		return Vector2i(0, Row.HIT)
	return Vector2i(int(_time / 0.25) % 4, Row.IDLE)


func _draw() -> void:
	if _sprite == null:
		return
	var size := CELL * SPRITE_SCALE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))  # the sheet faces right; he faces left
	draw_texture_rect_region(_sprite, Rect2(-size.x / 2.0, -size.y, size.x, size.y),
			Rect2(Vector2(frame()) * CELL, CELL))
	draw_set_transform(Vector2.ZERO)

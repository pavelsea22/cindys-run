class_name Fireball
extends Node2D
## The dragon's fire: leaves his mouth and travels left, easing to its height. From the ground
## it drops to the floor and rolls, low enough to jump over; from the air it flies level, high
## enough to stand under. Moved by DragonBattle on physics ticks; no physics body.

const TEXTURE_PATH := "res://assets/characters/fireball.png"
## Height of the fireball's center above the floor once it has dropped.
const ROLL_HEIGHT := 12.0
const DROP_SPEED := 160.0
## What hurts: smaller than the picture, to be forgiving.
const HIT_SIZE := Vector2(24, 16)
## One frame of the sheet (tools/make_fireball.py), where the head's center is in it, and how
## much it is scaled down.
const CELL := Vector2(324, 256)
const HEAD := Vector2(217, 128)
const SPRITE_SCALE := 0.115
## Frames 0 and 1 are the small ones it grows through; then 2 to 5 flicker.
const GROW_FRAMES := 2
const FRAME_COUNT := 6
const FPS := 12.0

var speed := 170.0
## The height (world y) it levels out at.
var target_y := 0.0
var age := 0.0

var _texture: Texture2D


func _ready() -> void:
	_texture = load(TEXTURE_PATH) as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Height above the floor for a fireball shot from the air at someone whose feet are
## `feet_height` up. The lowest still passes over a player standing on the floor. Pure.
static func air_height(feet_height: float) -> float:
	var lowest := PlayerController.HITBOX.y + HIT_SIZE.y / 2.0 + 12.0
	return clampf(feet_height + PlayerController.HITBOX.y / 2.0, lowest, 100.0)


## Which frame to show this long after leaving the mouth. Pure.
static func frame_at(seconds: float) -> int:
	var n := int(seconds * FPS)
	if n < GROW_FRAMES:
		return n
	return GROW_FRAMES + (n - GROW_FRAMES) % (FRAME_COUNT - GROW_FRAMES)


func step(dt: float) -> void:
	age += dt
	queue_redraw()
	position.x -= speed * dt
	position.y = move_toward(position.y, target_y, DROP_SPEED * dt)


func hits(player_center: Vector2) -> bool:
	var mine := Rect2(position - HIT_SIZE / 2.0, HIT_SIZE)
	return mine.intersects(Rect2(player_center - PlayerController.HITBOX / 2.0, PlayerController.HITBOX))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))  # the picture flies right
	draw_texture_rect_region(_texture, Rect2(-HEAD * SPRITE_SCALE, CELL * SPRITE_SCALE),
			Rect2(Vector2(frame_at(age) * CELL.x, 0), CELL))
	draw_set_transform(Vector2.ZERO)

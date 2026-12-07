class_name Fireball
extends Node2D
## The dragon's fire: leaves his mouth, drops to the floor and rolls left, low enough to jump
## over. Moved by DragonBattle on physics ticks; no physics body.

const TEXTURE_PATH := "res://assets/characters/fireball.png"
## Height of the fireball's center above the floor once it has dropped.
const ROLL_HEIGHT := 12.0
const DROP_SPEED := 160.0
## What hurts: smaller than the picture, to be forgiving.
const HIT_SIZE := Vector2(24, 16)
const DRAW_SIZE := Vector2(46, 23)

var speed := 170.0
var floor_y := 0.0

var _texture: Texture2D


func _ready() -> void:
	_texture = load(TEXTURE_PATH) as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func step(dt: float) -> void:
	position.x -= speed * dt
	position.y = minf(position.y + DROP_SPEED * dt, floor_y - ROLL_HEIGHT)


func hits(player_center: Vector2) -> bool:
	var mine := Rect2(position - HIT_SIZE / 2.0, HIT_SIZE)
	return mine.intersects(Rect2(player_center - PlayerController.HITBOX / 2.0, PlayerController.HITBOX))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))  # the picture flies right
	draw_texture_rect(_texture, Rect2(-DRAW_SIZE / 2.0, DRAW_SIZE), false)
	draw_set_transform(Vector2.ZERO)

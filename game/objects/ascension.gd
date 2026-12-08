class_name Ascension
extends Node2D
## A snake bite or a lost boss fight: the character sinks to the floor, becomes an angel with a harp,
## floats up and fades away. Purely visual (the player itself waits, hidden, and respawns
## when this ends). Place with origin on the floor.
##
## Sheet: 8 columns x 2 rows (collapsing, angel), made by tools/make_angel.py.

const CELL := Vector2(300, 340)
## Empty texels under the floor line in the sheet.
const PAD := 12.0
## Draws her standing frame about as tall as Cindy is in the game.
const SPRITE_SCALE := 0.137
const COLLAPSE_FRAME_SECONDS := 0.13
## When the angel appears: after the 8 collapse frames and a short rest.
const ANGEL_AT := 1.35
const TRANSFORM_FRAME_SECONDS := 0.2
const HARP_FPS := 6.0
const RISE_SPEED := 60.0
const FADE_SECONDS := 0.7
const DURATION := 3.8

var sheet: Texture2D
var age := 0.0


static func create(p_sheet: Texture2D) -> Ascension:
	var a := Ascension.new()
	a.sheet = p_sheet
	return a


func _ready() -> void:
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(dt: float) -> void:
	age += dt
	if age >= DURATION:
		queue_free()
		return
	queue_redraw()


## What to show `t` seconds in: (column, row) of the sheet. Pure.
static func frame_at(t: float) -> Vector2i:
	if t < ANGEL_AT:
		return Vector2i(mini(int(t / COLLAPSE_FRAME_SECONDS), 7), 0)
	var angel := t - ANGEL_AT
	var transforming := int(angel / TRANSFORM_FRAME_SECONDS)
	if transforming < 2:
		return Vector2i(transforming, 1)
	return Vector2i(2 + int((angel - 2 * TRANSFORM_FRAME_SECONDS) * HARP_FPS) % 6, 1)


## How far above the floor she has floated. Pure.
static func rise_at(t: float) -> float:
	return maxf(t - ANGEL_AT, 0.0) * RISE_SPEED


static func alpha_at(t: float) -> float:
	return clampf((DURATION - t) / FADE_SECONDS, 0.0, 1.0)


func _draw() -> void:
	var size := CELL * SPRITE_SCALE
	draw_texture_rect_region(sheet,
			Rect2(Vector2(-size.x / 2.0, -size.y + PAD * SPRITE_SCALE - rise_at(age)), size),
			Rect2(Vector2(frame_at(age)) * CELL, CELL), Color(1, 1, 1, alpha_at(age)))

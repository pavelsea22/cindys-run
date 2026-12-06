class_name KenneyTiles
extends RefCounted
## Helpers for Kenney's Pixel Platformer sheet (assets/kenney_pixel_platformer/tiles_packed.png):
## 20 columns of 18 px tiles; id = row * 20 + column.

const SHEET := "res://assets/kenney_pixel_platformer/tiles_packed.png"
const SIZE := 18
const COLUMNS := 20
## Scale that draws one 18 px tile as one 32 px world block.
const WORLD_SCALE := 32.0 / 18.0

const FLAG := 111
const POLE := 131
const DOOR_TOP := 130
const DOOR_BOTTOM := 150


static func coords(id: int) -> Vector2i:
	return Vector2i(id % COLUMNS, id / COLUMNS)


## A texture showing one tile, for sprites.
static func atlas(id: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = load(SHEET)
	tex.region = Rect2(Vector2(coords(id) * SIZE), Vector2(SIZE, SIZE))
	return tex


## A sprite of one tile, drawn at world scale, with its bottom-center at `bottom_center`.
static func sprite(id: int, bottom_center: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = atlas(id)
	s.scale = Vector2.ONE * WORLD_SCALE
	s.position = bottom_center - Vector2(0, 16)
	return s

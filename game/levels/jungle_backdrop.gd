class_name JungleBackdrop
extends Node2D
## What is behind a jungle level: one parallax layer, a forest baked into a single picture by
## tools/make_jungle.py (cheap to draw on a tablet). Purely visual.

## Matches tools/make_jungle.py: how far above the picture's bottom edge the trees stand.
const FOOT_UP := 30.0
## The colour of the picture's bottom edge, carried on below it (seen in the pits).
const DEEP := Color8(84, 138, 98)
## How far above the bottom of the level the trees stand (about where the floor is).
const FLOOR_UP := 128.0


static func create(bounds: Rect2) -> JungleBackdrop:
	var j := JungleBackdrop.new()
	j.name = "JungleBackdrop"
	j.z_index = -50
	var picture := LevelArt.texture("jungle", "backdrop")
	var layer := Parallax2D.new()
	layer.repeat_size = Vector2(picture.get_width(), 0)
	layer.repeat_times = 3
	layer.scroll_scale = Vector2(0.45, 1.0)
	var forest := Sprite2D.new()
	forest.texture = picture
	forest.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	forest.centered = false
	forest.position = Vector2(0, bounds.end.y - FLOOR_UP + FOOT_UP - picture.get_height())
	layer.add_child(forest)
	var deep := ColorRect.new()
	deep.color = DEEP
	deep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deep.position = forest.position + Vector2(0, picture.get_height())
	deep.size = Vector2(picture.get_width(), bounds.end.y + 64.0 - deep.position.y)
	layer.add_child(deep)
	j.add_child(layer)
	return j

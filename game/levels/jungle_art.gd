class_name JungleArt
extends RefCounted
## The jungle pictures (assets/jungle/, cut from the human's sheet by tools/make_jungle.py).
## The trees and plants share one texture, so drawing many of them stays cheap.

const DIR := "res://assets/jungle/"

## Held on to: a texture nothing holds is freed before it is drawn.
static var _loaded := {}


static func texture(name: String) -> Texture2D:
	if not _loaded.has(name):
		_loaded[name] = load(DIR + name + ".png")
	return _loaded[name]


## Where a picture is in the atlas.
static func region(name: String) -> Rect2:
	if not _loaded.has("places"):
		_loaded["places"] = (load(DIR + "atlas.json") as JSON).data
	var r: Array = _loaded["places"][name]
	return Rect2(r[0], r[1], r[2], r[3])


## Draws a picture standing on `foot` (middle of its bottom edge), `height` tall.
static func stand(on: CanvasItem, name: String, foot: Vector2, height: float, mirrored := false) -> void:
	var from := region(name)
	var size := from.size * (height / from.size.y)
	on.draw_set_transform(foot, 0.0, Vector2(-1.0 if mirrored else 1.0, 1.0))
	on.draw_texture_rect_region(texture("atlas"), Rect2(Vector2(-size.x / 2.0, -size.y), size), from)
	on.draw_set_transform(Vector2.ZERO)

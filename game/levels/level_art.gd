class_name LevelArt
extends RefCounted
## Painted level art cut from the human's sheets: a set is a folder in assets/ ("jungle",
## "meadow"). A set's small pictures share one texture, so drawing many of them stays cheap.

## Held on to: a texture nothing holds is freed before it is drawn.
static var _loaded := {}


static func texture(art: String, name: String) -> Texture2D:
	var path := "res://assets/%s/%s.png" % [art, name]
	if not _loaded.has(path):
		_loaded[path] = load(path)
	return _loaded[path]


## Where a picture is in a set's atlas.
static func region(art: String, name: String) -> Rect2:
	var path := "res://assets/%s/atlas.json" % art
	if not _loaded.has(path):
		_loaded[path] = (load(path) as JSON).data
	var r: Array = _loaded[path][name]
	return Rect2(r[0], r[1], r[2], r[3])


## Draws an atlas picture standing on `foot` (middle of its bottom edge), `height` tall.
static func stand(on: CanvasItem, art: String, name: String, foot: Vector2, height: float, mirrored := false) -> void:
	var from := region(art, name)
	var size := from.size * (height / from.size.y)
	on.draw_set_transform(foot, 0.0, Vector2(-1.0 if mirrored else 1.0, 1.0))
	on.draw_texture_rect_region(texture(art, "atlas"), Rect2(Vector2(-size.x / 2.0, -size.y), size), from)
	on.draw_set_transform(Vector2.ZERO)

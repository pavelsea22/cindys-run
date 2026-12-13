class_name GroundSkin
extends RefCounted
## Dresses a level's tilemaps in painted art: the "Ground" cells are drawn as grass over stones
## (planks as floating platforms) and the "Decor" cells as plants. The tilemaps are only hidden,
## so they still decide where everything is (edit them in Godot as usual). Purely visual.

## World pixels per picture pixel of the ground art.
const GROUND_SCALE := 0.32
## How far the grass sticks up above the ground's real top.
const TUFTS := 4.0
const EDGE := Color(0.25, 0.14, 0.08)
## Tile ids of the thin one-way planks.
const PLANKS := [48, 49, 50, 146, 147]
## Per art set: decor tile id -> [height, pictures to pick from], and the little extras.
const STYLES := {
	"jungle": {
		124: [30.0, ["bush", "fern"]],
		125: [34.0, ["bush_red", "bush_purple", "paradise"]],
		126: [58.0, ["monstera", "banana_plant", "bromeliad", "rock"]],
		"extras": ["bush", "fern", "bush_red", "bush_purple", "bromeliad"],
		"extra_height": Vector2(18, 26),
	},
	"meadow": {
		124: [22.0, ["leaves"]],
		125: [24.0, ["flowers", "flowers_big", "flowers_end"]],
		126: [32.0, ["mushrooms"]],
		"extras": ["leaves_small", "leaves", "leaves_small"],
		"extra_height": Vector2(10, 17),
	},
}
## The level is drawn in pieces this many cells wide, so the ones off screen cost nothing.
const CHUNK := 16


class Ground:
	extends Node2D
	## All the level's ground cells; `mine` are the ones this piece draws.
	var cells := {}
	var mine: Array[Vector2i] = []
	## First cell of each plank run in this piece -> how many cells long.
	var planks := {}
	var art := "jungle"
	var area: Rect2i
	var cell_size := 32.0
	var origin := Vector2.ZERO

	func _is_ground(c: Vector2i) -> bool:
		# Past the sides and below the map counts as ground, so there are no edges there.
		return cells.has(c) or c.x < area.position.x or c.x >= area.end.x or c.y >= area.end.y

	# One kind of thing at a time: switching textures costs a draw call each time.
	func _draw() -> void:
		var rocks := LevelArt.texture("ground", "stones")
		var grass := LevelArt.texture(art, "grass")
		for c in mine:
			var at := origin + Vector2(c) * cell_size
			draw_texture_rect_region(rocks, Rect2(at, Vector2.ONE * cell_size),
					Rect2(at / GROUND_SCALE, Vector2.ONE * cell_size / GROUND_SCALE))
		for c in mine:
			var at := origin + Vector2(c) * cell_size
			if not _is_ground(c + Vector2i.LEFT):
				draw_rect(Rect2(at, Vector2(3, cell_size)), EDGE)
			if not _is_ground(c + Vector2i.RIGHT):
				draw_rect(Rect2(at + Vector2(cell_size - 3, 0), Vector2(3, cell_size)), EDGE)
			if not _is_ground(c + Vector2i.DOWN):
				draw_rect(Rect2(at + Vector2(0, cell_size - 3), Vector2(cell_size, 3)), EDGE)
		var tops := mine.filter(func(c: Vector2i) -> bool: return not _is_ground(c + Vector2i.UP))
		var left_end := LevelArt.texture(art, "grass_left")
		var right_end := LevelArt.texture(art, "grass_right")
		var end_size := left_end.get_size() * GROUND_SCALE
		for c: Vector2i in tops:
			var at := origin + Vector2(c) * cell_size - Vector2(0, TUFTS)
			var from := end_size.x - 3.0 if not _is_ground(c + Vector2i.LEFT) else 0.0
			var to := cell_size + 3.0 - end_size.x if not _is_ground(c + Vector2i.RIGHT) else cell_size
			draw_texture_rect_region(grass,
					Rect2(at + Vector2(from, 0), Vector2(to - from, grass.get_height() * GROUND_SCALE)),
					Rect2(Vector2((at.x + from) / GROUND_SCALE, 0), Vector2((to - from) / GROUND_SCALE, grass.get_height())))
		for c: Vector2i in tops:
			if not _is_ground(c + Vector2i.LEFT):
				var at := origin + Vector2(c) * cell_size - Vector2(3, TUFTS)
				draw_texture_rect(left_end, Rect2(at, end_size), false)
		for c: Vector2i in tops:
			if not _is_ground(c + Vector2i.RIGHT):
				var at := origin + Vector2(c) * cell_size + Vector2(cell_size + 3.0 - end_size.x, -TUFTS)
				draw_texture_rect(right_end, Rect2(at, end_size), false)
		for c: Vector2i in planks:
			# The platform picture's grass is about a third of the way down, under its flowers.
			var platform: Texture2D = LevelArt.texture("meadow", "platform")
			var width: float = int(planks[c]) * cell_size + 6.0
			var size := Vector2(width, platform.get_height() * width / platform.get_width())
			draw_texture_rect(platform, Rect2(origin + Vector2(c) * cell_size - Vector2(3, size.y * 0.35), size), false)


class Plants:
	extends Node2D
	## [picture name, foot, height, mirrored]
	var plants: Array = []
	var art := "jungle"

	func _draw() -> void:
		for p: Array in plants:
			LevelArt.stand(self, art, p[0], p[1], p[2], p[3])


static func _ground_piece(ground: TileMapLayer, cells: Dictionary, art: String) -> Ground:
	var piece := Ground.new()
	piece.art = art
	piece.z_index = -2
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	piece.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	piece.cell_size = ground.tile_set.tile_size.x * ground.scale.x
	piece.origin = ground.position
	piece.area = ground.get_used_rect()
	piece.cells = cells
	return piece


static func _plant_piece(art: String) -> Plants:
	var piece := Plants.new()
	piece.art = art
	piece.z_index = -3
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return piece


## Hides the tilemaps and returns the nodes that draw in their place.
static func create(ground: TileMapLayer, decor: TileMapLayer, art: String, seed: int = 1) -> Array[Node2D]:
	var style: Dictionary = STYLES[art]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cells := {}
	var planks := {}
	for c in ground.get_used_cells():
		var atlas := ground.get_cell_atlas_coords(c)
		if atlas.y * KenneyTiles.COLUMNS + atlas.x in PLANKS:
			planks[c] = true
		else:
			cells[c] = true
	var cell_size := ground.tile_set.tile_size.x * ground.scale.x
	ground.modulate.a = 0.0
	## [picture name, foot, height, mirrored]
	var plants: Array = []
	var planted := {}
	if decor:
		for c in decor.get_used_cells():
			var atlas := decor.get_cell_atlas_coords(c)
			var kind: Array = style.get(atlas.y * KenneyTiles.COLUMNS + atlas.x, [])
			if kind.is_empty():
				continue
			var names: Array = kind[1]
			var foot := ground.position + (Vector2(c) + Vector2(0.5, 1.0)) * cell_size
			plants.append([names[rng.randi() % names.size()], foot, kind[0], rng.randf() < 0.5])
			planted[c.x] = true
		decor.modulate.a = 0.0
	# A few extra little ones along the grass, so it doesn't look bare.
	var tops: Array = cells.keys().filter(func(c: Vector2i) -> bool: return not cells.has(c + Vector2i.UP))
	tops.sort()
	var extras: Array = style.extras
	var heights: Vector2 = style.extra_height
	for c: Vector2i in tops:
		if rng.randf() < 0.14 and not planted.has(c.x) and cells.has(c + Vector2i.LEFT) and cells.has(c + Vector2i.RIGHT):
			var foot := ground.position + (Vector2(c) + Vector2(0.5, 0.0)) * cell_size
			plants.append([extras[rng.randi() % extras.size()], foot,
					rng.randf_range(heights.x, heights.y), rng.randf() < 0.5])

	var grounds := {}
	var greenery := {}
	for c: Vector2i in cells:
		var key := floori(float(c.x) / CHUNK)
		if not grounds.has(key):
			grounds[key] = _ground_piece(ground, cells, art)
		(grounds[key] as Ground).mine.append(c)
	for c: Vector2i in planks:
		if planks.has(c + Vector2i.LEFT):
			continue
		var length := 1
		while planks.has(c + Vector2i(length, 0)):
			length += 1
		var key := floori(float(c.x) / CHUNK)
		if not grounds.has(key):
			grounds[key] = _ground_piece(ground, cells, art)
		(grounds[key] as Ground).planks[c] = length
	for p: Array in plants:
		var key := floori((p[1].x - ground.position.x) / (cell_size * CHUNK))
		if not greenery.has(key):
			greenery[key] = _plant_piece(art)
		(greenery[key] as Plants).plants.append(p)
	var nodes: Array[Node2D] = []
	nodes.assign(greenery.values() + grounds.values())
	return nodes

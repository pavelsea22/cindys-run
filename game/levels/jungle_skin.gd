class_name JungleSkin
extends RefCounted
## Dresses a level's tilemaps in jungle art: the "Ground" cells are drawn as grass over stones,
## and the "Decor" cells as jungle plants. The tilemaps are only hidden, so they still decide
## where the ground and the plants are (edit them in Godot as usual). Purely visual.

## World pixels per picture pixel of the ground art.
const GROUND_SCALE := 0.4
## How far the grass tufts stick up above the ground's real top.
const TUFTS := 4.0
const EDGE := Color(0.18, 0.1, 0.06)
## Decor tile id -> [height, pictures to pick from].
const PLANTS := {
	124: [30.0, ["bush", "fern"]],
	125: [34.0, ["bush_red", "bush_purple", "paradise"]],
	126: [58.0, ["monstera", "banana_plant", "bromeliad", "rock"]],
}
## The level is drawn in pieces this many cells wide, so the ones off screen cost nothing.
const CHUNK := 16
const SMALL_PLANTS: Array[String] = ["bush", "fern", "bush_red", "bush_purple", "bromeliad"]


class Ground:
	extends Node2D
	## All the level's ground cells; `mine` are the ones this piece draws.
	var cells := {}
	var mine: Array[Vector2i] = []
	var area: Rect2i
	var cell_size := 32.0
	var origin := Vector2.ZERO

	func _is_ground(c: Vector2i) -> bool:
		# Past the sides and below the map counts as ground, so there are no edges there.
		return cells.has(c) or c.x < area.position.x or c.x >= area.end.x or c.y >= area.end.y

	# One kind of thing at a time: switching textures costs a draw call each time.
	func _draw() -> void:
		var rocks := JungleArt.texture("rocks")
		var grass := JungleArt.texture("grass")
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
		var left_end := JungleArt.texture("grass_left")
		var right_end := JungleArt.texture("grass_right")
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


class Plants:
	extends Node2D
	## [picture name, foot, height, mirrored]
	var plants: Array = []

	func _draw() -> void:
		for p: Array in plants:
			JungleArt.stand(self, p[0], p[1], p[2], p[3])


static func _ground_piece(ground: TileMapLayer, cells: Dictionary) -> Ground:
	var piece := Ground.new()
	piece.z_index = -2
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	piece.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	piece.cell_size = ground.tile_set.tile_size.x * ground.scale.x
	piece.origin = ground.position
	piece.area = ground.get_used_rect()
	piece.cells = cells
	return piece


static func _plant_piece() -> Plants:
	var piece := Plants.new()
	piece.z_index = -3
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return piece


## Hides the tilemaps and returns the nodes that draw in their place.
static func create(ground: TileMapLayer, decor: TileMapLayer, seed: int = 1) -> Array[Node2D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cells := {}
	for c in ground.get_used_cells():
		cells[c] = true
	var cell_size := ground.tile_set.tile_size.x * ground.scale.x
	ground.modulate.a = 0.0
	## [picture name, foot, height, mirrored]
	var plants: Array = []
	var planted := {}
	if decor:
		for c in decor.get_used_cells():
			var atlas := decor.get_cell_atlas_coords(c)
			var kind: Array = PLANTS.get(atlas.y * KenneyTiles.COLUMNS + atlas.x, [])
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
	for c: Vector2i in tops:
		if rng.randf() < 0.14 and not planted.has(c.x) and cells.has(c + Vector2i.LEFT) and cells.has(c + Vector2i.RIGHT):
			var foot := ground.position + (Vector2(c) + Vector2(0.5, 0.0)) * cell_size
			plants.append([SMALL_PLANTS[rng.randi() % SMALL_PLANTS.size()], foot,
					rng.randf_range(18.0, 26.0), rng.randf() < 0.5])

	var grounds := {}
	var greenery := {}
	for c: Vector2i in cells:
		var key := floori(float(c.x) / CHUNK)
		if not grounds.has(key):
			grounds[key] = _ground_piece(ground, cells)
		(grounds[key] as Ground).mine.append(c)
	for p: Array in plants:
		var key := floori((p[1].x - ground.position.x) / (cell_size * CHUNK))
		if not greenery.has(key):
			greenery[key] = _plant_piece()
		(greenery[key] as Plants).plants.append(p)
	var nodes: Array[Node2D] = []
	nodes.assign(greenery.values() + grounds.values())
	return nodes

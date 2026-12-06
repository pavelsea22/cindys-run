extends SceneTree
## One-time generator for Level 1 and the Kenney tileset. Run once:
##   godot --headless --path . -s tools/build_level_01.gd
## After that, level_01.tscn is the source of truth: edit it in Godot's tilemap editor.
## Re-running this script overwrites any hand edits to the level.

const TILESET_PATH := "res://game/levels/pixel_platformer_tileset.tres"
const LEVEL_PATH := "res://game/levels/level_01.tscn"

## Legend: '#' ground (picks grass, edge and fill tiles from its neighbours), '=' wooden
## one-way plank, '1' '2' spawns, 'C' checkpoint, 'E' exit door, 'b' 'f' 't' decorations.
const LAYOUT: Array[String] = [
	"#                                                                                                      #",
	"#                                                                                                      #",
	"#                                                                                                      #",
	"#                                                                                                      #",
	"#                                                                                                      #",
	"#                                                                                                      #",
	"#                                                                                                      #",
	"#                                                           t   f                                      #",
	"#                                                         #########                                    #",
	"#                                                         #########                                    #",
	"#                                                     ===                                   b     E    #",
	"#                   b                                                                    ###############",
	"#                 #####                           ===                         ==       #################",
	"#  1 2   b  t  ############        f C         b                    C                ###################",
	"###############################  #########   ##########################  ####    #######################",
	"###############################  #########   ##########################  ####    #######################",
	"###############################  #########   ##########################  ####    #######################",
	"###############################  #########   ##########################  ####    #######################",
]

## Ground tiles: the full ground family (grass/dirt/snow sets), crates and blocks are solid.
const SOLID_IDS := [
	0, 1, 2, 3, 4, 5, 6, 9, 10, 11, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31,
	40, 41, 42, 43, 60, 61, 62, 63, 80, 81, 82, 83, 100, 101, 102, 103, 104,
	120, 121, 122, 123, 140, 141, 142, 143,
]
## Thin platforms you can jump up through.
const ONE_WAY_IDS := [48, 49, 50, 146, 147]
const DECOR := {"b": 124, "f": 125, "t": 126}


func _initialize() -> void:
	var tileset := _build_tileset()
	ResourceSaver.save(tileset, TILESET_PATH)
	tileset = load(TILESET_PATH)
	var scene := _build_level(tileset)
	var err := ResourceSaver.save(scene, LEVEL_PATH)
	print("tileset -> %s, level -> %s (%s)" % [TILESET_PATH, LEVEL_PATH, error_string(err)])
	quit()


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(KenneyTiles.SIZE, KenneyTiles.SIZE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, PlayerController.WORLD_LAYER)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load(KenneyTiles.SHEET)
	src.texture_region_size = Vector2i(KenneyTiles.SIZE, KenneyTiles.SIZE)
	ts.add_source(src, 0)
	var h := KenneyTiles.SIZE / 2.0
	for id in 180:
		var c := KenneyTiles.coords(id)
		src.create_tile(c)
		var data := src.get_tile_data(c, 0)
		if id in SOLID_IDS:
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]))
		elif id in ONE_WAY_IDS:
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-h, -h), Vector2(h, -h), Vector2(h, -h + 5), Vector2(-h, -h + 5)]))
			data.set_collision_polygon_one_way(0, 0, true)
	return ts


func _is_ground(row: int, col: int) -> bool:
	if row < 0 or row >= LAYOUT.size():
		return row >= LAYOUT.size()  # below the map counts as ground (no bottom edge)
	var line: String = LAYOUT[row]
	if col < 0 or col >= line.length():
		return true
	return line[col] == "#"


## Picks the Kenney ground tile from the 3x3 neighbourhood: grass on top, dirt below,
## edge tiles on the left/right, a dark bottom edge where nothing is underneath.
func _ground_tile(row: int, col: int) -> int:
	var top_open := not _is_ground(row - 1, col)
	var bottom_open := not _is_ground(row + 1, col)
	var left_open := not _is_ground(row, col - 1)
	var right_open := not _is_ground(row, col + 1)
	var base: int
	if top_open:
		base = 0 if bottom_open else 20
	else:
		base = 140 if bottom_open else 120
	var offset := 2
	if left_open and right_open:
		offset = 0
	elif left_open:
		offset = 1
	elif right_open:
		offset = 3
	return base + offset


func _build_level(tileset: TileSet) -> PackedScene:
	var root := Node2D.new()
	root.name = "Level01"
	root.set_script(load("res://game/levels/level.gd"))
	root.set("level_name", "Level 1")

	var decor := TileMapLayer.new()
	decor.name = "Decor"
	decor.tile_set = tileset
	decor.scale = Vector2.ONE * KenneyTiles.WORLD_SCALE
	root.add_child(decor)
	decor.owner = root

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tileset
	ground.scale = Vector2.ONE * KenneyTiles.WORLD_SCALE
	root.add_child(ground)
	ground.owner = root

	var checkpoint_scene: PackedScene = load("res://game/objects/checkpoint.tscn")
	var exit_scene: PackedScene = load("res://game/objects/level_exit.tscn")
	var checkpoints := 0
	const T := 32.0

	for row in LAYOUT.size():
		var line: String = LAYOUT[row]
		var plank_run := 0
		for col in line.length():
			var ch := line[col]
			var cell := Vector2i(col, row)
			var floor_point := Vector2((col + 0.5) * T, (row + 1) * T)
			match ch:
				"#":
					ground.set_cell(cell, 0, KenneyTiles.coords(_ground_tile(row, col)))
				"=":
					var left := col > 0 and line[col - 1] == "="
					var right := col + 1 < line.length() and line[col + 1] == "="
					var id := 49
					if not left:
						id = 48
					elif not right:
						id = 50
					ground.set_cell(cell, 0, KenneyTiles.coords(id))
				"1", "2":
					var m := Marker2D.new()
					m.name = "Spawn" + ch
					m.position = floor_point - Vector2(0, PlayerController.HITBOX.y / 2.0)
					root.add_child(m)
					m.owner = root
				"C":
					checkpoints += 1
					var cp := checkpoint_scene.instantiate()
					cp.name = "Checkpoint%d" % checkpoints
					cp.position = floor_point
					root.add_child(cp)
					cp.owner = root
				"E":
					var ex := exit_scene.instantiate()
					ex.name = "Exit"
					ex.position = floor_point
					root.add_child(ex)
					ex.owner = root
				_:
					if DECOR.has(ch):
						decor.set_cell(cell, 0, KenneyTiles.coords(DECOR[ch]))

	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed

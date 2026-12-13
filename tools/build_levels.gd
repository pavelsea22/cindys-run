extends SceneTree
## Builds level scenes from text layouts in tools/levels/level_0N.txt.
##   godot --headless --path . -s tools/build_levels.gd -- 2 3      # rebuild Levels 2 and 3
##   godot --headless --path . -s tools/build_levels.gd -- tileset  # rebuild the shared tileset
##   godot --headless --path . -s tools/build_levels.gd -- 1 --out=user://preview  # build elsewhere, to compare
## Each level_0N.tscn is a normal scene you can then edit in Godot's tilemap editor.
## Rebuilding a level overwrites hand edits to it, so name only the levels you mean.
##
## Layout legend: '#' ground (grass/sand/snow top, edge and fill tiles picked from its
## neighbours), '=' one-way plank, '1' '2' spawns, 'C' checkpoint, 'E' exit door (the grand one, if the level has a boss),
## 'c' carrot, 'D' the dragon, 'S' the snowman, 'G' the gorilla, 'z' a snake, 'm' a monkey (up in the air), 'P' Piggy (story; only shown with the Story setting on), 'b' 'f' 't' decorations (which tile depends on the level).

const TILESET_PATH := "res://game/levels/pixel_platformer_tileset.tres"

## Per level: name, top tile family (0 = grass, 40 = sand, 80 = snow), sky, decorations.
const LEVELS := {
	1: {"name": "Level 1", "top": 0, "sky": Color(0.62, 0.86, 0.96), "decor": {"b": 124, "f": 125, "t": 126}, "meadow": true},
	2: {"name": "Level 2", "landscape": 1, "top": 40, "sky": Color(0.98, 0.86, 0.68), "decor": {"b": 127, "f": 124, "t": 127}},
	3: {"name": "Level 3", "landscape": 2, "top": 80, "sky": Color(0.78, 0.87, 0.96), "decor": {"b": 145, "f": 125, "t": 126}},
	4: {"name": "Level 4", "top": 0, "sky": Color(0.66, 0.86, 0.72), "decor": {"b": 124, "f": 125, "t": 126}, "jungle": true},
}

## Ground tiles: the full ground family (grass/dirt/snow sets), crates and blocks are solid.
const SOLID_IDS := [
	0, 1, 2, 3, 4, 5, 6, 9, 10, 11, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31,
	40, 41, 42, 43, 60, 61, 62, 63, 80, 81, 82, 83, 100, 101, 102, 103, 104,
	120, 121, 122, 123, 140, 141, 142, 143,
]
## Thin platforms you can jump up through.
const ONE_WAY_IDS := [48, 49, 50, 146, 147]


var LAYOUT: Array[String] = []
var _top_base := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("Name what to build: level numbers (e.g. -- 2 3) and/or 'tileset'.")
		quit()
		return
	if "tileset" in args:
		print("tileset -> %s" % error_string(ResourceSaver.save(_build_tileset(), TILESET_PATH)))
	var tileset: TileSet = load(TILESET_PATH)
	var out_dir := "res://game/levels"
	for a in args:
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out_dir)
	for a in args:
		if a.begins_with("--") or not a.is_valid_int():
			continue
		var n := int(a)
		var cfg: Dictionary = LEVELS[n]
		LAYOUT.clear()
		for line in FileAccess.get_file_as_string("res://tools/levels/level_%02d.txt" % n).split("\n"):
			if line != "":
				LAYOUT.append(line)
		_top_base = cfg.top
		var path := out_dir.path_join("level_%02d.tscn" % n)
		var err := ResourceSaver.save(_build_level(tileset, cfg), path)
		print("%s -> %s (%d x %d blocks)" % [cfg.name, error_string(err), LAYOUT[0].length(), LAYOUT.size()])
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


## Picks the Kenney ground tile from the 3x3 neighbourhood: the level's top style (grass,
## sand or snow) where open to the sky, dirt below, edge tiles on the left/right, a dark
## bottom edge where nothing is underneath.
func _ground_tile(row: int, col: int) -> int:
	var top_open := not _is_ground(row - 1, col)
	var bottom_open := not _is_ground(row + 1, col)
	var left_open := not _is_ground(row, col - 1)
	var right_open := not _is_ground(row, col + 1)
	var base: int
	if top_open:
		base = _top_base if bottom_open else _top_base + 20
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


func _build_level(tileset: TileSet, cfg: Dictionary) -> PackedScene:
	var root := Node2D.new()
	root.name = (cfg.name as String).replace(" ", "")
	root.set_script(load("res://game/levels/level.gd"))
	root.set("level_name", cfg.name)
	root.set("sky_color", cfg.sky)
	root.set("jungle", cfg.get("jungle", false))
	root.set("landscape", cfg.get("landscape", 0))
	root.set("meadow", cfg.get("meadow", false))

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
	var carrot_scene: PackedScene = load("res://game/objects/carrot.tscn")
	var piggy_scene: PackedScene = load("res://game/objects/piggy.tscn")
	var checkpoints := 0
	var boss_scenes := {"D": "Dragon", "S": "Snowman", "G": "Gorilla"}
	var carrots := 0
	var snakes := 0
	var monkeys := 0
	var monkey_scene: PackedScene = load("res://game/objects/monkey.tscn")
	var snake_scene: PackedScene = load("res://game/objects/snake.tscn")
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
					ex.set("grand", LAYOUT.any(func(l: String) -> bool: return "D" in l or "S" in l or "G" in l))  # behind a boss
					ex.position = floor_point
					root.add_child(ex)
					ex.owner = root
				"D", "S", "G":
					var boss_name: String = boss_scenes[ch]
					var boss: Node2D = load("res://game/objects/%s.tscn" % boss_name.to_lower()).instantiate()
					boss.name = boss_name
					boss.position = floor_point
					root.add_child(boss)
					boss.owner = root
				"m":
					monkeys += 1
					var monkey := monkey_scene.instantiate()
					monkey.name = "Monkey%d" % monkeys
					monkey.position = floor_point
					var below := row + 1
					while below < LAYOUT.size() and LAYOUT[below][col] != "#":
						below += 1
					monkey.set("perch_height", (below - row - 1) * T)
					root.add_child(monkey)
					monkey.owner = root
				"z":
					snakes += 1
					var snake := snake_scene.instantiate()
					snake.name = "Snake%d" % snakes
					snake.position = floor_point
					root.add_child(snake)
					snake.owner = root
				"P":
					var piggy := piggy_scene.instantiate()
					piggy.name = "Piggy"
					piggy.position = floor_point
					root.add_child(piggy)
					piggy.owner = root
				"c":
					carrots += 1
					var carrot := carrot_scene.instantiate()
					carrot.name = "Carrot%d" % carrots
					carrot.position = floor_point
					root.add_child(carrot)
					carrot.owner = root
				_:
					if cfg.decor.has(ch):
						decor.set_cell(cell, 0, KenneyTiles.coords(cfg.decor[ch]))

	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed

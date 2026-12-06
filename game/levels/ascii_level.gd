class_name AsciiLevel
extends RefCounted
## Builds a placeholder room from text, for feel testing.
## Legend: '#' solid block, '=' one-way platform (jump up through it),
## '1'..'4' player spawn, 'c' carrot, anything else is empty.
## Real levels will be TileMapLayer scenes; this exists so feel tests are quick to edit.

const TILE := 32
const ONE_WAY_THICKNESS := 8
const SOLID_COLOR := Color(0.35, 0.45, 0.38)
const ONE_WAY_COLOR := Color(0.75, 0.6, 0.35)
const CARROT_SCENE := "res://game/objects/carrot.tscn"


class Result:
	extends RefCounted
	var root: Node2D
	## Spawn character ('1', '2', ...) -> world position of the hitbox center.
	var spawns: Dictionary = {}
	var size: Vector2
	## Number of collision shapes created (horizontal runs are merged into one shape).
	var shape_count: int = 0
	var carrots: Array[Node2D] = []


static func build(lines: PackedStringArray, tile: int = TILE) -> Result:
	var result := Result.new()
	result.root = Node2D.new()
	result.root.name = "AsciiLevel"
	var width := 0
	for line in lines:
		width = maxi(width, line.length())
	result.size = Vector2(width * tile, lines.size() * tile)

	var solids := StaticBody2D.new()
	solids.name = "Solids"
	result.root.add_child(solids)

	for row in lines.size():
		var line := lines[row]
		var col := 0
		while col < line.length():
			var ch := line[col]
			if ch == "#" or ch == "=":
				var start := col
				while col < line.length() and line[col] == ch:
					col += 1
				_add_run(solids, result.root, start, col - start, row, tile, ch == "=")
				result.shape_count += 1
				continue
			if ch == "c":
				var carrot: Node2D = load(CARROT_SCENE).instantiate()
				carrot.position = Vector2((col + 0.5) * tile, (row + 1) * tile)
				result.root.add_child(carrot)
				result.carrots.append(carrot)
			if ch >= "1" and ch <= "4":
				# Feet on the bottom edge of this cell; player hitbox is 28 px tall.
				result.spawns[ch] = Vector2((col + 0.5) * tile, (row + 1) * tile - 14)
			col += 1
	return result


static func _add_run(body: StaticBody2D, visuals: Node2D, col: int, length: int, row: int, tile: int, one_way: bool) -> void:
	var height := ONE_WAY_THICKNESS if one_way else tile
	var rect_size := Vector2(length * tile, height)
	var top_left := Vector2(col * tile, row * tile)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = rect_size
	shape.shape = rect
	shape.position = top_left + rect_size / 2.0
	shape.one_way_collision = one_way
	body.add_child(shape)

	var block := ColorRect.new()
	block.position = top_left
	block.size = rect_size
	block.color = ONE_WAY_COLOR if one_way else SOLID_COLOR
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visuals.add_child(block)

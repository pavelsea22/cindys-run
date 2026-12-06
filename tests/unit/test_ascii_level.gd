extends GutTest

var _roots: Array[Node] = []


func after_each() -> void:
	for r in _roots:
		r.free()
	_roots.clear()


func _build(lines: Array) -> AsciiLevel.Result:
	var r := AsciiLevel.build(PackedStringArray(lines))
	_roots.append(r.root)
	return r


func test_horizontal_runs_merge_into_one_shape() -> void:
	var r := _build(["####", "    "])
	assert_eq(r.shape_count, 1)


func test_solids_and_one_ways_are_separate_runs() -> void:
	var r := _build(["##==##"])
	assert_eq(r.shape_count, 3)


func test_one_way_platforms_have_one_way_collision() -> void:
	var r := _build(["==="])
	var shape := r.root.get_node("Solids").get_child(0) as CollisionShape2D
	assert_true(shape.one_way_collision)


func test_spawns_stand_on_the_cell_floor() -> void:
	var r := _build(["  1 ", "####"])
	assert_eq(r.spawns["1"], Vector2(2.5 * 32, 32 - 14))


func test_size_uses_longest_line() -> void:
	var r := _build(["##", "#####"])
	assert_eq(r.size, Vector2(5 * 32, 2 * 32))


func test_test_room_has_both_spawns() -> void:
	var room_script := load("res://game/levels/test_room.gd")
	var r := _build(room_script.MAP)
	assert_has(r.spawns, "1")
	assert_has(r.spawns, "2")


func test_c_places_a_carrot_on_the_cell_floor() -> void:
	var r := _build(["  c ", "####"])
	assert_eq(r.carrots.size(), 1)
	assert_eq(r.carrots[0].position, Vector2(2.5 * 32, 32))

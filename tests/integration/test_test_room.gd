extends GutTest
## Runs the real test room with real collision, driving Cindy from a scripted input source.

var room: Node2D


func before_each() -> void:
	room = load("res://game/levels/test_room.tscn").instantiate()
	add_child_autofree(room)
	await wait_physics_frames(2)


func _drive(dicts: Array) -> PlayerController:
	var cindy: PlayerController = room.players[0]
	cindy.input_source = ReplayInputSource.from_dicts(dicts)
	return cindy


func test_cindy_spawns_and_lands_on_floor() -> void:
	var cindy := _drive([])
	await wait_physics_frames(30)
	assert_true(cindy.is_on_floor())


func test_cindy_runs_right_on_real_floor() -> void:
	var cindy := _drive([])
	await wait_physics_frames(10)
	var start_x := cindy.global_position.x
	var frames: Array = []
	for i in 30:
		frames.append({"x": 1.0})
	cindy.input_source = ReplayInputSource.from_dicts(frames)
	await wait_physics_frames(30)
	assert_gt(cindy.global_position.x, start_x + 60.0)
	assert_true(cindy.is_on_floor())


func test_cindy_jumps_and_lands_again() -> void:
	var cindy := _drive([])
	await wait_physics_frames(10)
	var floor_y := cindy.global_position.y
	var frames: Array = [{"jp": true, "jh": true}]
	for i in 15:
		frames.append({"jh": true})
	cindy.input_source = ReplayInputSource.from_dicts(frames)
	await wait_physics_frames(16)
	assert_lt(cindy.global_position.y, floor_y - 40.0, "should be well above the floor mid-jump")
	await wait_physics_frames(60)
	assert_true(cindy.is_on_floor())
	assert_almost_eq(cindy.global_position.y, floor_y, 1.0)


func test_player_two_is_not_spawned_until_they_join() -> void:
	assert_eq(room.players.size(), 1)

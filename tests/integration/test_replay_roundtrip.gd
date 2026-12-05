extends GutTest
## Record a scripted run with the real recorder, then replay it with the real runner:
## the two paths must match. This is what makes replay tests trustworthy.

const SCRIPTED_TICKS := 150


func _scripted_inputs() -> Array:
	var out: Array = []
	for i in SCRIPTED_TICKS:
		var jump := i >= 30 and i < 50
		out.append({"x": 1.0 if i < 120 else 0.0, "jp": i == 30, "jh": jump})
	return out


func test_recorded_run_replays_identically() -> void:
	var room: Node2D = load("res://game/levels/test_room.tscn").instantiate()
	add_child(room)
	await wait_physics_frames(5)
	var cindy: PlayerController = room.players[0]
	cindy.input_source = ReplayInputSource.from_dicts(_scripted_inputs())

	room.recorder.start(room.players, room.scene_file_path)
	await wait_physics_frames(Replay.SETTLE_TICKS + SCRIPTED_TICKS + 2)
	var data: Dictionary = room.recorder.stop()
	room.free()
	await wait_physics_frames(2)

	assert_eq(data.players.size(), 1)
	assert_gte(data.players[0].frames.size(), SCRIPTED_TICKS)
	var expected := Replay.decode_path(data.players[0].path)
	assert_gt(expected[-1].x - expected[0].x, 200.0, "the scripted run should cover ground")

	var runner := ReplayRunner.create(data)
	add_child_autofree(runner)
	await wait_for_signal(runner.finished, 20)
	assert_eq(runner.result.size(), 1)
	var r := Replay.compare_paths(expected, runner.result[0], 0.05)
	assert_true(r.ok, r.message)

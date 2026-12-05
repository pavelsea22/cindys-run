extends GutTest


func test_frames_round_trip() -> void:
	var frames: Array[InputFrame] = [InputFrame.make(1.0, true, true), InputFrame.make(-0.25, false, false)]
	var back := Replay.decode_frames(Replay.encode_frames(frames))
	assert_eq(back.size(), 2)
	assert_eq(back[0].move_x, 1.0)
	assert_true(back[0].jump_pressed)
	assert_eq(back[1].move_x, -0.25)
	assert_false(back[1].jump_held)


func test_paths_round_trip_to_hundredths() -> void:
	var path := PackedVector2Array([Vector2(1.234, 5.678)])
	var back := Replay.decode_path(Replay.encode_path(path))
	assert_almost_eq(back[0].x, 1.23, 0.001)
	assert_almost_eq(back[0].y, 5.68, 0.001)


func test_compare_accepts_small_differences() -> void:
	var a := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var b := PackedVector2Array([Vector2(0, 1), Vector2(11, 0)])
	assert_true(Replay.compare_paths(a, b, 2.0).ok)


func test_compare_reports_first_drift() -> void:
	var a := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 0)])
	var b := PackedVector2Array([Vector2(0, 0), Vector2(15, 0), Vector2(30, 0)])
	var r := Replay.compare_paths(a, b, 2.0)
	assert_false(r.ok)
	assert_string_contains(r.message, "tick 1")


func test_compare_fails_when_replay_is_short() -> void:
	var r := Replay.compare_paths(PackedVector2Array([Vector2.ZERO, Vector2.ZERO]), PackedVector2Array([Vector2.ZERO]))
	assert_false(r.ok)


func test_tuning_changes_lists_only_changed_values() -> void:
	var changes := Replay.tuning_changes({"jump_height": 80.0, "run_speed": 160.0}, {"jump_height": 96.0, "run_speed": 160.0})
	assert_eq(changes.size(), 1)
	assert_string_contains(changes[0], "jump_height")


func test_save_and_load_round_trip() -> void:
	var data := {
		"version": 1, "level": "res://x.tscn", "tuning": {"cindy": {"run_speed": 160.0}},
		"players": [{"character": "cindy", "easy": false, "start": [1.0, 2.0],
			"frames": [[1.0, 0, 0], [0.0, 1, 1]], "path": [[1.0, 2.0], [3.0, 4.0]]}],
	}
	var path := "user://test_replay_roundtrip.json"
	assert_eq(Replay.save_file(data, path), OK)
	var back := Replay.load_file(path)
	assert_eq(back.level, "res://x.tscn")
	assert_eq(back.players[0].frames.size(), 2)
	assert_eq(back.players[0].path[1], [3.0, 4.0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

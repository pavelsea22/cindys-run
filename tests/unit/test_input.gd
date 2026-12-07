extends GutTest


func test_frame_round_trips_through_dict() -> void:
	var f := InputFrame.make(-0.5, true, true)
	var back := InputFrame.from_dict(f.to_dict())
	assert_eq(back.move_x, -0.5)
	assert_true(back.jump_pressed)
	assert_true(back.jump_held)


func test_move_x_is_clamped() -> void:
	assert_eq(InputFrame.make(2.0, false, false).move_x, 1.0)


func test_replay_plays_frames_then_idles() -> void:
	var src := ReplayInputSource.from_dicts([{"x": 1.0}, {"x": -1.0, "jp": true, "jh": true}])
	assert_eq(src.next_frame().move_x, 1.0)
	var second := src.next_frame()
	assert_eq(second.move_x, -1.0)
	assert_true(second.jump_pressed)
	assert_true(src.is_finished())
	assert_eq(src.next_frame().move_x, 0.0)


func test_vertical_input_round_trips_and_old_frames_have_none() -> void:
	var f := InputFrame.make(0.5, true, true, -1.0)
	var back := InputFrame.from_dict(f.to_dict())
	assert_eq(back.move_y, -1.0)
	assert_false(InputFrame.make(1.0, false, false).to_dict().has("y"), "replay files unchanged when unused")
	assert_eq(InputFrame.from_dict({"x": 1.0, "jp": false, "jh": false}).move_y, 0.0)

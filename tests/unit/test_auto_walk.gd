extends GutTest

var walk: AutoWalk


func before_each() -> void:
	walk = AutoWalk.new()


func test_walks_right_with_no_input() -> void:
	var f := walk.apply(InputFrame.new(), true, true, false)
	assert_eq(f.move_x, 1.0)


func test_stops_at_the_edge_of_a_pit() -> void:
	var f := walk.apply(InputFrame.new(), true, false, false)
	assert_eq(f.move_x, 0.0)


func test_jump_at_the_edge_goes_forward() -> void:
	var f := walk.apply(InputFrame.make(0, true, true), true, false, false)
	assert_eq(f.move_x, 1.0)
	assert_true(f.jump_pressed)


func test_keeps_moving_forward_in_the_air() -> void:
	var f := walk.apply(InputFrame.new(), false, false, true)
	assert_eq(f.move_x, 1.0)


func test_a_tap_holds_jump_for_the_whole_jump() -> void:
	var f := walk.apply(InputFrame.new(), false, true, true)  # button released, still jumping
	assert_true(f.jump_held)
	f = walk.apply(InputFrame.new(), true, true, false)  # landed
	assert_false(f.jump_held)


func test_arrows_steer_and_set_the_direction() -> void:
	var f := walk.apply(InputFrame.make(-1, false, false), true, true, false)
	assert_eq(f.move_x, -1.0)
	f = walk.apply(InputFrame.new(), true, true, false)
	assert_eq(f.move_x, -1.0, "keeps walking left after the arrow is released")


func test_jumping_from_a_standstill_leaves_at_running_speed() -> void:
	var f := walk.apply(InputFrame.make(0, true, true), true, false, false)
	assert_eq(AutoWalk.launch_speed(f, true, 0.0, 160.0), 160.0)
	assert_eq(AutoWalk.launch_speed(f, false, 30.0, 160.0), 30.0, "only on takeoff")


func test_air_brake_stops_drifting_forward() -> void:
	var f := walk.apply(InputFrame.new(), false, false, true, true)
	assert_eq(f.move_x, 0.0)

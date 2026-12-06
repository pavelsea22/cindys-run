extends GutTest

const PHONE := Vector2(1168, 540)  # a landscape phone in canvas units

var t: TouchState


func before_each() -> void:
	t = TouchState.new()
	t.layout(PHONE, false)


func _center(player: int, kind: TouchState.Kind) -> Vector2:
	return t.find(player, kind).center


func test_one_player_layout_has_three_buttons_in_the_bottom_corners() -> void:
	assert_eq(t.buttons.size(), 3)
	assert_lt(_center(0, TouchState.Kind.LEFT).x, PHONE.x * 0.25)
	assert_gt(_center(0, TouchState.Kind.JUMP).x, PHONE.x * 0.75)
	for b in t.buttons:
		assert_gt(b.center.y, PHONE.y * 0.6, "buttons sit at the bottom")


func test_holding_right_moves_right() -> void:
	t.touch_down(0, _center(0, TouchState.Kind.RIGHT))
	assert_eq(t.move_x(0), 1.0)
	t.touch_up(0)
	assert_eq(t.move_x(0), 0.0)


func test_sliding_from_left_to_right_switches_direction() -> void:
	t.touch_down(3, _center(0, TouchState.Kind.LEFT))
	assert_eq(t.move_x(0), -1.0)
	t.touch_move(3, _center(0, TouchState.Kind.RIGHT))
	assert_eq(t.move_x(0), 1.0)


func test_run_and_jump_with_two_fingers() -> void:
	t.touch_down(0, _center(0, TouchState.Kind.RIGHT))
	t.touch_down(1, _center(0, TouchState.Kind.JUMP))
	assert_eq(t.move_x(0), 1.0)
	assert_true(t.is_held(0, TouchState.Kind.JUMP))
	t.touch_up(1)
	assert_false(t.is_held(0, TouchState.Kind.JUMP))
	assert_eq(t.move_x(0), 1.0, "lifting the jump finger keeps running")


func test_right_side_of_screen_jumps_in_one_player_mode() -> void:
	t.touch_down(0, Vector2(PHONE.x * 0.7, PHONE.y * 0.5))
	assert_true(t.is_held(0, TouchState.Kind.JUMP))


func test_top_bar_area_does_not_jump() -> void:
	t.touch_down(0, Vector2(PHONE.x * 0.9, PHONE.y * 0.05))
	assert_false(t.is_held(0, TouchState.Kind.JUMP))


func test_empty_left_area_does_nothing() -> void:
	t.touch_down(0, Vector2(PHONE.x * 0.3, PHONE.y * 0.3))
	assert_eq(t.move_x(0), 0.0)
	assert_false(t.is_held(0, TouchState.Kind.JUMP))


func test_two_player_layout_gives_each_player_their_own_edge() -> void:
	t.layout(PHONE, true)
	assert_eq(t.buttons.size(), 6)
	t.touch_down(0, _center(0, TouchState.Kind.RIGHT))
	t.touch_down(1, _center(1, TouchState.Kind.JUMP))
	assert_eq(t.move_x(0), 1.0)
	assert_false(t.is_held(0, TouchState.Kind.JUMP))
	assert_true(t.is_held(1, TouchState.Kind.JUMP))
	assert_eq(t.move_x(1), 0.0)
	for b in t.buttons:
		if b.player == 0:
			assert_lt(b.center.x, PHONE.x / 2.0)
		else:
			assert_gt(b.center.x, PHONE.x / 2.0)


func test_relayout_lifts_all_fingers() -> void:
	t.touch_down(0, _center(0, TouchState.Kind.RIGHT))
	t.layout(PHONE, true)
	assert_eq(t.move_x(0), 0.0)


func test_touch_source_reports_jump_press_once() -> void:
	var src := TouchInputSource.create(t, 0)
	t.touch_down(0, _center(0, TouchState.Kind.JUMP))
	assert_true(src.next_frame().jump_pressed)
	var second := src.next_frame()
	assert_false(second.jump_pressed)
	assert_true(second.jump_held)


func test_merged_source_adds_directions_and_never_double_presses() -> void:
	var a := ReplayInputSource.from_dicts([{"x": 1.0, "jp": true, "jh": true}, {"x": 1.0, "jh": true}])
	var b := ReplayInputSource.from_dicts([{"x": 0.0}, {"x": 0.0, "jp": true, "jh": true}])
	var m := MergedInputSource.of([a, b])
	var f1 := m.next_frame()
	assert_true(f1.jump_pressed)
	var f2 := m.next_frame()
	assert_false(f2.jump_pressed, "second source pressing while jump is already held is not a new press")
	assert_eq(f2.move_x, 1.0)


func test_controls_show_by_default_only_on_touch_devices() -> void:
	assert_false(TouchControls.should_show_by_default(false, false, false, 0), "Mac, Windows, Linux: no")
	assert_true(TouchControls.should_show_by_default(false, false, true, 0), "phone or tablet app: yes")
	assert_false(TouchControls.should_show_by_default(false, false, true, 1), "Android handheld with built-in gamepad: no")
	assert_true(TouchControls.should_show_by_default(true, true, false, 0), "browser on a phone: yes")
	assert_false(TouchControls.should_show_by_default(true, false, false, 0), "browser with a mouse: no")


func test_this_computer_does_not_count_as_touch() -> void:
	# Tests run on desktop Linux with "emulate touch from mouse" on, the setting that fooled
	# Godot's own touchscreen check.
	assert_false(TouchControls.device_has_touch())

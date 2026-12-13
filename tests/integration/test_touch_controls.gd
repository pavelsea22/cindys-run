extends GutTest
## Touch buttons drive the real players in Level 1.

var level: Level
var touch: TouchControls


func before_each() -> void:
	GameSettings.reset("user://test_settings.cfg")
	TouchControls.two_player = false
	TouchControls.forced_visible = true
	level = load("res://game/levels/level_01.tscn").instantiate()
	add_child_autofree(level)
	await wait_physics_frames(5)
	touch = level._touch


func after_each() -> void:
	GameSettings.reset("user://test_settings.cfg")
	TouchControls.two_player = false
	TouchControls.forced_visible = false


func _tap(finger: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = pos
	e.pressed = pressed
	touch._input(e)


func _center(player: int, kind: TouchState.Kind) -> Vector2:
	return touch.state.find(player, kind).center


func test_controls_are_shown_when_forced() -> void:
	assert_true(touch.shown)
	assert_eq(touch.state.buttons.size(), 3)


func test_holding_the_right_button_runs_cindy_right() -> void:
	var cindy: PlayerController = level.players[0]
	var x0 := cindy.global_position.x
	_tap(0, _center(0, TouchState.Kind.RIGHT), true)
	await wait_physics_frames(30)
	_tap(0, _center(0, TouchState.Kind.RIGHT), false)
	assert_gt(cindy.global_position.x, x0 + 50.0)


func test_jump_button_jumps() -> void:
	var cindy: PlayerController = level.players[0]
	var y0 := cindy.global_position.y
	_tap(1, _center(0, TouchState.Kind.JUMP), true)
	await wait_physics_frames(15)
	assert_lt(cindy.global_position.y, y0 - 30.0)
	_tap(1, _center(0, TouchState.Kind.JUMP), false)


func test_two_player_mode_lets_baby_bear_join_and_play() -> void:
	touch._toggle_two_player()
	assert_eq(touch.state.buttons.size(), 6)
	_tap(2, _center(1, TouchState.Kind.JUMP), true)
	await wait_physics_frames(3)
	_tap(2, _center(1, TouchState.Kind.JUMP), false)
	assert_eq(level.players.size(), 2, "Baby Bear joins with his jump button")
	touch._toggle_two_player()
	await wait_physics_frames(2)
	assert_eq(level.players.size(), 1, "back to 1P sends Baby Bear home")


func test_camera_zooms_in_while_touch_controls_show() -> void:
	assert_eq(level._camera.zoom_scale, Level.TOUCH_ZOOM)
	assert_almost_eq(level._camera.zoom.x, Level.TOUCH_ZOOM, 0.01, "one player standing still: full zoom-in")
	touch.toggle_forced()  # hide them, as on a computer
	assert_eq(level._camera.zoom_scale, 1.0)


func test_portrait_hint_shows_then_fades_away() -> void:
	touch._apply_layout(Vector2(540, 1100))
	assert_true(touch._portrait_hint.visible, "shown on turning to portrait")
	await wait_physics_frames(60)
	assert_true(touch._portrait_hint.visible, "still there after 1 s")
	await wait_physics_frames(60 * 4)
	assert_false(touch._portrait_hint.visible, "gone after ~3.6 s")
	touch._apply_layout(Vector2(1100, 540))
	touch._apply_layout(Vector2(540, 1100))
	assert_true(touch._portrait_hint.visible, "shown again after rotating back to portrait")


func test_hidden_controls_appear_on_a_real_touch_but_not_a_mouse_click() -> void:
	touch.toggle_forced()  # hide, like a desktop browser
	assert_false(touch.shown)
	var click := InputEventScreenTouch.new()
	click.pressed = true
	click.device = InputEvent.DEVICE_ID_EMULATION  # a mouse click turned into a touch
	touch._input(click)
	assert_false(touch.shown, "mouse clicks don't count")
	var finger := InputEventScreenTouch.new()
	finger.pressed = true
	finger.device = 0
	touch._input(finger)
	assert_true(touch.shown, "a real finger shows the controls")
	assert_eq(level._camera.zoom_scale, Level.TOUCH_ZOOM)


func test_easy_button_steps_player_one_through_the_modes() -> void:
	var p: PlayerController = level.players[0]
	var button: Button = touch._easy_buttons[0]
	assert_true(button.visible)
	assert_eq(button.text, "Normal")
	button.pressed.emit()
	assert_eq(p.assists.mode(), Assists.Mode.EASY)
	assert_eq(button.text, "Easy")
	button.pressed.emit()
	assert_true(p.assists.walks())
	assert_eq(button.text, "Walk")
	button.pressed.emit()
	assert_eq(p.assists.mode(), Assists.Mode.NORMAL)


func test_second_easy_button_only_with_two_players() -> void:
	assert_false(touch._easy_buttons[1].visible)
	touch._toggle_two_player()
	assert_true(touch._easy_buttons[1].visible)
	assert_eq(touch._easy_buttons[1].text, "Bear: Normal")


func test_easy_setting_carries_into_the_next_level() -> void:
	touch._easy_buttons[0].pressed.emit()
	touch._easy_buttons[0].pressed.emit()
	var next: Level = load("res://game/levels/level_02.tscn").instantiate()
	add_child_autofree(next)
	await wait_physics_frames(3)
	assert_true(next.players[0].assists.walks(), "walk mode stays on in the next level")
	assert_eq(next._touch._easy_buttons[0].text, "Walk")


func test_two_player_toolbar_fits_after_labels_change() -> void:
	TouchControls.two_player = true
	touch.show_easy_modes([Assists.Mode.NORMAL, Assists.Mode.NORMAL])
	for size: Vector2 in [Vector2(480, 800), Vector2(960, 540), Vector2(720, 540)]:
		touch._apply_layout(size)
		var bar: HBoxContainer = touch._bar
		assert_gt(bar.position.x, 0.0)
		assert_lt(bar.position.x + bar.size.x * bar.scale.x, size.x)

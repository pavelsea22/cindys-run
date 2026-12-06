extends GutTest
## The browser's "Tap to play" screen holds the level until the first tap.

var level: Level


func before_each() -> void:
	level = load("res://game/levels/level_01.tscn").instantiate()
	level.show_start_screen = true
	add_child_autofree(level)
	await wait_physics_frames(3)


func _start_screen() -> StartScreen:
	for c in level.get_children():
		if c is StartScreen:
			return c
	return null


func test_level_waits_until_tap() -> void:
	assert_not_null(_start_screen())
	assert_eq(level.process_mode, Node.PROCESS_MODE_DISABLED)
	var cindy: PlayerController = level.players[0]
	var y := cindy.global_position.y
	await wait_physics_frames(20)
	assert_eq(cindy.global_position.y, y, "nothing moves behind the start screen")

	var lift := InputEventScreenTouch.new()
	lift.pressed = false
	_start_screen()._input(lift)
	await wait_physics_frames(2)
	assert_null(_start_screen(), "a tap dismisses it")
	assert_eq(level.process_mode, Node.PROCESS_MODE_INHERIT)


func test_pressing_down_alone_does_not_dismiss() -> void:
	var press := InputEventScreenTouch.new()
	press.pressed = true
	_start_screen()._input(press)
	await wait_physics_frames(2)
	assert_not_null(_start_screen(), "audio can only start on release, so wait for it")

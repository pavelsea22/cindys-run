extends GutTest
## Piggy in the real Level 1: only with the Story setting on, blocks the way until the
## conversation ends with "let me pass", freezes players while talking.

var level: Level
var cindy: PlayerController
var piggy: Piggy


func _make(story: bool) -> void:
	GameSettings.story = story
	level = load("res://game/levels/level_01.tscn").instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	piggy = level.get_node("Piggy")
	cindy = level.spawn_player(0, InputSource.new())
	await wait_physics_frames(5)


func after_each() -> void:
	GameSettings.story = false


## Puts Cindy on the plateau a little left of Piggy, out of her reach.
func _put_near() -> void:
	cindy.global_position = piggy.global_position + Vector2(-140, -PlayerController.HITBOX.y / 2.0)
	cindy.reset_physics_interpolation()


func test_story_off_means_no_piggy() -> void:
	await _make(false)
	assert_false(piggy.visible)
	cindy.input_source = ReplayInputSource.from_dicts(_run_right(200))
	_put_near()
	await wait_physics_frames(120)
	assert_false(level.is_talking())
	assert_gt(cindy.global_position.x, piggy.global_position.x + Piggy.WALL_X, "walked straight past")


func test_walking_up_to_piggy_starts_the_talk() -> void:
	await _make(true)
	assert_true(piggy.visible)
	cindy.input_source = ReplayInputSource.from_dicts(_run_right(200))
	_put_near()
	await wait_physics_frames(60)
	assert_true(level.is_talking())
	assert_true(cindy.frozen)
	assert_true(level._bubbles.is_showing())
	assert_string_contains(level._bubbles.shown_text, "Stop")
	await wait_physics_frames(120)
	assert_lt(cindy.global_position.x, piggy.global_position.x + Piggy.WALL_X, "can't walk past while talking")


func test_wall_blocks_until_she_lets_you_pass() -> void:
	await _make(true)
	# Behind the trigger's back: skip the talk and check only the wall.
	cindy.global_position = piggy.global_position + Vector2(Piggy.WALL_X - 60, -60)
	cindy.reset_physics_interpolation()
	level._piggy = null  # no talking, so the wall alone decides
	cindy.input_source = ReplayInputSource.from_dicts(_run_right(90))
	await wait_physics_frames(90)
	var wall_x := piggy.global_position.x + Piggy.WALL_X
	assert_lt(cindy.global_position.x, wall_x)
	piggy.let_pass()
	cindy.input_source = ReplayInputSource.from_dicts(_run_right(90))
	await wait_physics_frames(90)
	assert_gt(cindy.global_position.x, wall_x)


func test_talking_through_with_jump_lets_you_by() -> void:
	await _make(true)
	var bot := OneButtonBot.new()
	bot.player = cindy
	cindy.input_source = bot
	cindy.assists.set_mode(Assists.Mode.WALK)
	_put_near()
	await wait_physics_frames(30)
	assert_true(level.is_talking())
	var saw_choices := false
	for i in 3000:
		await wait_physics_frames(1)
		saw_choices = saw_choices or not level._bubbles.shown_options.is_empty()
		if not level.is_talking():
			break
	assert_true(saw_choices, "Cindy got answers to pick from")
	assert_false(level.is_talking())
	assert_true(piggy.passed)
	assert_false(cindy.frozen)
	var start_x := piggy.position.x
	await wait_frames(30)
	assert_lt(piggy.position.x, start_x, "she trots off to the left")
	await wait_for_signal(level.completed, 20)
	assert_true(level.is_complete, "walked on to the door")


func test_story_switched_off_mid_talk_lets_players_go() -> void:
	await _make(true)
	cindy.input_source = ReplayInputSource.from_dicts(_run_right(400))
	_put_near()
	await wait_physics_frames(60)
	assert_true(level.is_talking())
	GameSettings.story = false
	await wait_physics_frames(3)
	assert_false(level.is_talking())
	assert_false(cindy.frozen)
	assert_false(level._bubbles.is_showing())


func test_menu_switch_flips_and_saves_story() -> void:
	await _make(false)
	level._toggle_story()
	assert_true(GameSettings.story)
	GameSettings.story = false
	GameSettings.reset(GameSettings.path, true)
	GameSettings.load_once()
	assert_true(GameSettings.story, "remembered")


func _run_right(ticks: int) -> Array:
	var out: Array = []
	for i in ticks:
		out.append({"x": 1.0, "jp": false, "jh": false})
	return out


class FakeKeys extends InputSource:
	var jump := false
	var x := 0.0
	var _was := false
	func next_frame() -> InputFrame:
		var pressed := jump and not _was
		_was = jump
		return InputFrame.make(x, pressed, jump)
	func is_active() -> bool:
		return _was


## Playing alone, the arrow keys (player 2's) answer Piggy without bringing Baby Bear in.
func test_arrow_keys_answer_without_joining() -> void:
	await _make(true)
	var keys := FakeKeys.new()
	level._p2_source = keys
	cindy.input_source = ReplayInputSource.from_dicts(_run_right(100))
	_put_near()
	await wait_physics_frames(40)
	assert_true(level.is_talking())
	for i in 400:  # press Up (jump) now and then until the answers show
		keys.jump = i % 20 == 0
		await wait_physics_frames(1)
		if level._talk and level._talk.dialogue.is_choice() and level._talk.is_ready():
			break
	keys.jump = false
	assert_true(level._talk.dialogue.is_choice(), "Up went on through Piggy's lines")
	keys.x = 1.0
	await wait_physics_frames(2)
	assert_eq(level._talk.highlight, 1, "right arrow moved the highlight")
	assert_eq(level.players.size(), 1, "Baby Bear didn't join")

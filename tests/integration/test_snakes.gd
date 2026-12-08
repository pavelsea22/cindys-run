extends GutTest
## Snakes in the real Level 2. (That the level can still be finished, normally and with one
## button, is covered by tests/levels.)

var level: Level
var cindy: PlayerController
var snake: Snake


func before_each() -> void:
	level = load("res://game/levels/level_02.tscn").instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	snake = level.get_node("Snake2")
	cindy = level.spawn_player(0, InputSource.new())
	await wait_physics_frames(3)


func _stand(offset: float) -> void:
	cindy.global_position = snake.global_position + Vector2(offset, -PlayerController.HITBOX.y / 2.0)
	cindy.reset_physics_interpolation()


func test_level_two_has_snakes() -> void:
	assert_eq(level._snakes.size(), 4)


func test_stepping_on_a_snake_kills_and_respawns() -> void:
	watch_signals(cindy)
	var start := cindy.spawn_position
	_stand(0)
	await wait_physics_frames(3)
	assert_signal_emitted(cindy, "died")
	assert_true(cindy.is_dying())
	var angels := level.get_children().filter(func(n: Node) -> bool: return n is Ascension)
	assert_eq(angels.size(), 1, "one angel, however long she lies on the snake")
	assert_null(level.get_node_or_null("Tombstone_cindy"))
	await wait_physics_frames(int(Ascension.DURATION * 60) + 5)
	assert_false(cindy.is_dying())
	assert_almost_eq(cindy.global_position.x, start.x, 4.0)


func test_standing_next_to_one_is_safe() -> void:
	watch_signals(cindy)
	_stand(-40)
	await wait_physics_frames(30)
	assert_signal_not_emitted(cindy, "died")
	assert_eq(snake.facing, -1)


func test_baby_bear_is_bitten_too() -> void:
	var bear := level.spawn_player(1, InputSource.new(), CharacterDef.baby_bear())
	watch_signals(bear)
	bear.global_position = snake.global_position + Vector2(0, -PlayerController.HITBOX.y / 2.0)
	await wait_physics_frames(3)
	assert_signal_emitted(bear, "died")


## Walk mode throws at snakes by itself; here that is held off, to check the walking.
func _no_throwing() -> void:
	level._throws.enemies.clear()


func test_walk_mode_waits_in_front_of_a_snake() -> void:
	_no_throwing()
	watch_signals(cindy)
	cindy.assists.set_mode(Assists.Mode.WALK)
	_stand(-70)
	await wait_physics_frames(90)
	assert_signal_not_emitted(cindy, "died")
	assert_lt(cindy.global_position.x, snake.global_position.x - 20.0)
	assert_almost_eq(cindy.velocity.x, 0.0, 1.0)


func test_walk_mode_clears_it_with_one_jump() -> void:
	_no_throwing()
	watch_signals(cindy)
	cindy.assists.set_mode(Assists.Mode.WALK)
	_stand(-70)
	await wait_physics_frames(60)
	var frames: Array[InputFrame] = [InputFrame.make(0, true, true)]
	cindy.input_source = ReplayInputSource.from_frames(frames)
	await wait_physics_frames(90)
	assert_signal_not_emitted(cindy, "died")
	assert_gt(cindy.global_position.x, snake.global_position.x + 30.0)


## Drops her onto the snake from above, this far to one side of its middle.
func _drop(offset: float) -> void:
	_stand(offset)
	cindy.global_position.y -= 60.0
	cindy.reset_physics_interpolation()


func test_landing_on_a_snake_kills_it_and_bounces() -> void:
	watch_signals(cindy)
	_drop(0)
	var rose := false
	for i in 60:
		await wait_physics_frames(1)
		rose = rose or (snake.dead and cindy.velocity.y < 0.0)
	assert_true(snake.dead)
	assert_true(rose, "bounced")
	assert_signal_not_emitted(cindy, "died")
	await wait_physics_frames(60)
	assert_false(snake.visible)
	_stand(0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(cindy, "died", "a dead snake can't bite")


func test_landing_on_its_edge_counts_too() -> void:
	watch_signals(cindy)
	_drop(-22)
	await wait_physics_frames(60)
	assert_true(snake.dead)
	assert_signal_not_emitted(cindy, "died")

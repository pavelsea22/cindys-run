extends GutTest
## The Gorilla fight at the end of the jungle. What it shares with the other bosses (life, angel,
## respawn) is covered by test_dragon.gd.

var level: Level
var cindy: PlayerController
var gorilla: Gorilla


func before_each() -> void:
	level = load(Level.GORILLA_LEVEL).instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	gorilla = level.get_node("Gorilla")
	cindy = level.spawn_player(0, InputSource.new())
	level.skip_to_boss()
	level.battle.tuning = level.battle.tuning.duplicate()
	level.battle.tuning.player_health = 99
	await wait_physics_frames(5)


func _stand(distance: float, throwing: bool = false) -> void:
	var frames: Array[InputFrame] = []
	for i in 3000:
		frames.append(InputFrame.make(0, false, false, 0.0, throwing))
	cindy.input_source = ReplayInputSource.from_frames(frames)
	cindy.global_position = gorilla.global_position + Vector2(Gorilla.FRONT_X - distance, -PlayerController.HITBOX.y / 2.0)
	cindy.reset_physics_interpolation()


func _next_shot(previous: Coconut = null) -> Coconut:
	for i in 400:
		for shot: Coconut in level.battle.shots:
			if shot != previous:
				return shot
		await wait_physics_frames(1)
	return null


func test_he_takes_turns_between_a_lob_and_a_low_roll() -> void:
	_stand(220)
	await wait_physics_frames(10)
	assert_eq(gorilla.frame().y, Gorilla.Row.BEAT, "beats his chest first")
	var first := await _next_shot()
	assert_false(first.low)
	var second := await _next_shot(first)
	assert_true(second.low)


func test_walk_mode_only_gets_low_ones() -> void:
	cindy.assists.set_mode(Assists.Mode.WALK)
	_stand(220)
	var first := await _next_shot()
	assert_true(first.low)
	var second := await _next_shot(first)
	assert_true(second.low)


func test_a_coconut_takes_life() -> void:
	_stand(220)
	await _next_shot()
	await wait_physics_frames(90)
	assert_eq(level.battle.health_of(cindy).current, 98)


func test_beating_him_opens_the_door_and_he_leaves() -> void:
	_stand(200, true)
	var door: LevelExit = level.get_node("Exit")
	assert_true(door.grand)
	await wait_for_signal(level.battle.won, 40)
	assert_true(gorilla.defeated)
	assert_true(door.visible)
	await wait_physics_frames(200)
	assert_false(gorilla.visible)
	var frames: Array[InputFrame] = []
	for i in 600:
		frames.append(InputFrame.make(1.0, false, false))
	cindy.input_source = ReplayInputSource.from_frames(frames)
	await wait_physics_frames(200)
	assert_true(level.is_complete)

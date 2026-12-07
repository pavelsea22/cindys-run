extends GutTest
## The Evil Snowman fight in the real Level 3. What it shares with the dragon (life, angel,
## respawn) is covered by test_dragon.gd.

var level: Level
var cindy: PlayerController
var snowman: Snowman


func before_each() -> void:
	level = load(Level.SNOWMAN_LEVEL).instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	snowman = level.get_node("Snowman")
	cindy = level.spawn_player(0, InputSource.new())
	level.skip_to_boss()
	level.battle.tuning = level.battle.tuning.duplicate()
	level.battle.tuning.player_health = 99
	await wait_physics_frames(5)


## Puts Cindy in the arena, this far in front of him.
func _stand(distance: float, throwing: bool = false) -> void:
	var frames: Array[InputFrame] = []
	for i in 3000:
		frames.append(InputFrame.make(0, false, false, 0.0, throwing))
	cindy.input_source = ReplayInputSource.from_frames(frames)
	cindy.global_position = snowman.global_position + Vector2(Snowman.FRONT_X - distance, -PlayerController.HITBOX.y / 2.0)
	cindy.reset_physics_interpolation()


func _first_shot() -> Snowball:
	for i in 300:
		if not level.battle.shots.is_empty():
			return level.battle.shots[0]
		await wait_physics_frames(1)
	return null


func _life() -> int:
	return level.battle.health_of(cindy).current


func test_a_lob_hits_her_if_she_stands_still() -> void:
	_stand(200)
	var ball := await _first_shot()
	assert_not_null(ball)
	assert_false(ball.low)
	await wait_physics_frames(90)
	assert_eq(_life(), 98)


func test_stepping_aside_dodges_the_lob() -> void:
	_stand(200)
	await _first_shot()
	_stand(280)
	await wait_physics_frames(90)
	assert_eq(_life(), 99)


func test_walk_mode_gets_a_low_ball_she_can_jump() -> void:
	cindy.assists.set_mode(Assists.Mode.WALK)
	_stand(260)
	var ball := await _first_shot()
	assert_true(ball.low)
	for i in 120:
		if not is_instance_valid(ball) or ball.position.x - cindy.global_position.x < 50.0:
			break
		await wait_physics_frames(1)
	var frames: Array[InputFrame] = [InputFrame.make(0, true, true)]
	for i in 200:
		frames.append(InputFrame.make(0, false, true))
	cindy.input_source = ReplayInputSource.from_frames(frames)
	await wait_physics_frames(60)
	assert_eq(_life(), 99)


func test_carrots_melt_him_and_open_the_door() -> void:
	_stand(200, true)
	var door: LevelExit = level.get_node("Exit")
	assert_true(door.grand)
	assert_false(door.visible)
	await wait_for_signal(level.battle.won, 30)
	assert_true(snowman.defeated)
	assert_true(door.visible)
	assert_true(level.battle.shots.is_empty())
	await wait_physics_frames(200)
	assert_eq(snowman.frame(), Vector2i(3, Snowman.Row.MELT), "a puddle with a hat")
	var frames: Array[InputFrame] = []
	for i in 600:
		frames.append(InputFrame.make(1.0, false, false))
	cindy.input_source = ReplayInputSource.from_frames(frames)
	await wait_physics_frames(200)
	assert_true(level.is_complete, "walked past him to the door")


func test_a_carrot_destroys_a_snowball() -> void:
	_stand(200)
	var ball := await _first_shot()
	await wait_physics_frames(20)
	var carrot := ThrownCarrot.create(ball.position, snowman.target())
	level.add_child(carrot)
	level.battle.carrots.append(carrot)
	await wait_physics_frames(2)
	assert_true(ball.is_splashing())
	assert_true(level.battle.carrots.is_empty(), "used up")
	await wait_physics_frames(70)
	assert_eq(_life(), 99)
	assert_eq(snowman.health.current, snowman.health.maximum)


func test_throwing_breaks_some_of_his_snowballs() -> void:
	_stand(280, true)
	var broken := {}
	for i in 400:
		await wait_physics_frames(1)
		for shot: Snowball in level.battle.shots:
			if shot.is_splashing() and shot.position.y < snowman.floor_y() - Snowball.SIZE:
				broken[shot.get_instance_id()] = true
	assert_gt(broken.size(), 0)


func test_with_her_back_to_him_carrots_fly_the_other_way() -> void:
	_stand(200)
	var frames: Array[InputFrame] = [InputFrame.make(-1.0, false, false)]
	for i in 600:
		frames.append(InputFrame.make(0, false, false, 0.0, true))
	cindy.input_source = ReplayInputSource.from_frames(frames)
	await wait_physics_frames(5)
	assert_eq(cindy.facing(), -1)
	var carrot: ThrownCarrot = level.battle.carrots[0]
	var start := carrot.position.x
	await wait_physics_frames(15)
	assert_lt(carrot.position.x, start - 50.0)
	await wait_physics_frames(120)
	assert_eq(snowman.health.current, snowman.health.maximum, "none reached him")


func test_baby_bear_throws_honey_and_cindy_carrots() -> void:
	var frames: Array[InputFrame] = []
	for i in 600:
		frames.append(InputFrame.make(0, false, false, 0.0, true))
	var bear := level.spawn_player(1, ReplayInputSource.from_frames(frames), CharacterDef.baby_bear())
	_stand(200, true)
	bear.global_position = cindy.global_position + Vector2(-40, 0)
	bear.reset_physics_interpolation()
	await wait_physics_frames(5)
	var kinds := level.battle.carrots.map(func(c: ThrownCarrot) -> bool: return c.honey)
	assert_has(kinds, true)
	assert_has(kinds, false)

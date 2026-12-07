extends GutTest
## The dragon fight in the real Level 2.

var level: Level
var cindy: PlayerController
var dragon: Dragon


func before_each() -> void:
	level = load(Level.DRAGON_LEVEL).instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	dragon = level.get_node("Dragon")
	cindy = level.spawn_player(0, InputSource.new())
	level.skip_to_dragon()
	await wait_physics_frames(5)


## Puts Cindy in the arena, this far in front of the dragon, with this input held.
func _fight(distance: float, throwing: bool = false, x: float = 0.0) -> void:
	var frames: Array[InputFrame] = []
	for i in 3000:
		frames.append(InputFrame.make(x, false, false, 0.0, throwing))
	cindy.input_source = ReplayInputSource.from_frames(frames)
	cindy.global_position = dragon.global_position + Vector2(Dragon.FRONT_X - distance, -PlayerController.HITBOX.y / 2.0)
	cindy.reset_physics_interpolation()


func test_shortcut_starts_just_before_the_fight() -> void:
	assert_lt(cindy.global_position.x, dragon.global_position.x + Dragon.FRONT_X - dragon.arena_length)
	assert_gt(cindy.global_position.x, dragon.global_position.x - 700.0)
	assert_false(level.battle.is_fighting(cindy))
	assert_null(level.battle.health_of(cindy), "no life meter outside the fight")


func test_dragon_blocks_the_way() -> void:
	_fight(100, false, 1.0)
	await wait_physics_frames(90)
	assert_lt(cindy.global_position.x, dragon.global_position.x + Dragon.FRONT_X)


func test_carrots_beat_the_dragon_and_open_the_way() -> void:
	level.battle.tuning = level.battle.tuning.duplicate()
	level.battle.tuning.player_health = 99
	_fight(200, true)
	var door: LevelExit = level.get_node("Exit")
	assert_true(door.grand)
	assert_false(door.visible, "no door until he is beaten")
	await wait_for_signal(level.battle.won, 30)
	assert_true(door.visible)
	assert_false(door.is_open(), "still swinging open")
	assert_true(dragon.defeated)
	assert_false(level.battle.is_fighting(cindy))
	_fight(40, false, 1.0)
	await wait_physics_frames(200)
	assert_true(door.is_open())
	assert_true(level.is_complete, "walked to the door behind him")


func test_fire_takes_life_until_she_floats_up_and_respawns() -> void:
	watch_signals(level.battle)
	var deaths := [0]
	cindy.died.connect(func(_at: Vector2) -> void: deaths[0] += 1)
	_fight(200)
	await wait_for_signal(level.battle.player_defeated, 40)
	assert_signal_emitted(level.battle, "player_defeated")
	assert_eq(deaths[0], 1)
	assert_true(cindy.is_dying())
	assert_false(cindy.visible)
	var angels := level.get_children().filter(func(n: Node) -> bool: return n is Ascension)
	assert_eq(angels.size(), 1, "an angel where she fell")
	assert_null(level.get_node_or_null("Tombstone_cindy"), "no tombstone in battle")
	await wait_physics_frames(int(Ascension.DURATION * 60) + 5)
	assert_true(cindy.visible)
	assert_false(cindy.is_dying())
	assert_almost_eq(cindy.global_position.x, level.checkpoint.respawn_position().x, 4.0)
	await wait_physics_frames(2)
	assert_false(level.battle.is_fighting(cindy))
	assert_eq(level.battle.health_of(cindy).current, level.battle.tuning.player_health)


func test_reset_while_floating_up_brings_her_straight_back() -> void:
	cindy.die(Ascension.DURATION)
	cindy.respawn()
	assert_true(cindy.visible)
	assert_false(cindy.is_dying())


func test_no_jump_trail_during_the_fight() -> void:
	cindy.show_trail = true
	await wait_physics_frames(10)
	assert_gt(cindy._trail.get_point_count(), 0)
	_fight(200)
	await wait_physics_frames(10)
	assert_eq(cindy._trail.get_point_count(), 0)


func test_both_characters_have_an_angel() -> void:
	for def in [CharacterDef.cindy(), CharacterDef.baby_bear()]:
		assert_not_null(def.angel_sheet, def.id)
		assert_eq(def.angel_sheet.get_size(), Ascension.CELL * Vector2(8, 2), def.id)


## A fight where she can't die, and he takes off on every jump.
func _flying_fight() -> void:
	level.battle.tuning = level.battle.tuning.duplicate()
	level.battle.tuning.player_health = 99
	level.battle.tuning.fly_chance = 1.0
	dragon.setup(level.battle.tuning)
	_fight(200)
	await wait_physics_frames(10)


func _jump() -> void:
	var frames: Array[InputFrame] = [InputFrame.make(0, true, true)]
	for i in 25:
		frames.append(InputFrame.make(0, false, true))
	cindy.input_source = ReplayInputSource.from_frames(frames)


func test_a_jump_can_make_him_take_off_and_land_again() -> void:
	await _flying_fight()
	assert_false(dragon.is_flying())
	_jump()
	await wait_physics_frames(40)
	assert_true(dragon.is_flying())
	assert_gt(dragon.altitude(), 30.0)
	await wait_physics_frames(int(level.battle.tuning.fly_seconds * 60) + 60)
	assert_false(dragon.is_flying())
	assert_almost_eq(dragon.altitude(), 0.0, 0.5)


func test_he_shoots_from_the_air_over_her_head() -> void:
	await _flying_fight()
	_jump()
	var health := 99
	for i in 200:
		await wait_physics_frames(1)
		if dragon.is_flying() and not level.battle.fireballs.is_empty():
			break
	assert_false(level.battle.fireballs.is_empty(), "fired while flying")
	var fire: Fireball = level.battle.fireballs[0]
	assert_lt(fire.target_y, dragon.floor_y() - PlayerController.HITBOX.y, "levels out above her head")
	health = level.battle.health_of(cindy).current
	await wait_physics_frames(100)
	assert_eq(level.battle.health_of(cindy).current, health, "standing under it is safe")


func test_walk_mode_jumps_do_not_make_him_fly() -> void:
	await _flying_fight()
	cindy.assists.set_mode(Assists.Mode.WALK)
	_jump()
	await wait_physics_frames(40)
	assert_false(dragon.is_flying())

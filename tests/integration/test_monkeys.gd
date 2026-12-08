extends GutTest
## Monkeys and coconuts in the real Level 4. (That the level can be finished, normally and with
## one button, is covered by tests/levels.)

var level: Level
var cindy: PlayerController
var monkey: Monkey


func before_each() -> void:
	level = load("res://game/levels/level_04.tscn").instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	monkey = level.get_node("Monkey1")
	cindy = level.spawn_player(0, InputSource.new())
	await wait_physics_frames(3)


func _stand(offset: float) -> void:
	cindy.global_position = monkey.global_position + Vector2(offset, monkey.perch_height - PlayerController.HITBOX.y / 2.0)
	cindy.reset_physics_interpolation()


func _first_coconut() -> Coconut:
	for i in 200:
		if not level._coconuts.is_empty():
			return level._coconuts[0]
		await wait_physics_frames(1)
	return null


func test_level_four_has_monkeys() -> void:
	assert_eq(level._monkeys.size(), 7)
	assert_true(level.jungle)


func test_the_jungle_art_replaces_the_tiles_and_the_ground_stays_solid() -> void:
	assert_eq((level.get_node("Ground") as TileMapLayer).modulate.a, 0.0)
	assert_not_null(level.get_node_or_null("JungleBackdrop"))
	assert_gt(level.get_children().filter(func(n: Node) -> bool: return n is GroundSkin.Ground).size(), 0)
	await wait_physics_frames(30)
	assert_true(cindy.is_on_floor())


func test_a_coconut_bonks_someone_who_stands_still() -> void:
	watch_signals(cindy)
	_stand(-150)
	assert_not_null(await _first_coconut())
	await wait_physics_frames(90)
	assert_signal_emitted(cindy, "died")


func test_stepping_aside_dodges_it() -> void:
	watch_signals(cindy)
	_stand(-150)
	await _first_coconut()
	_stand(-220)
	await wait_physics_frames(90)
	assert_signal_not_emitted(cindy, "died")


func test_no_throws_out_of_range() -> void:
	_stand(-monkey.tuning.throw_range - 60.0)
	await wait_physics_frames(150)
	assert_true(level._coconuts.is_empty())


func test_not_at_a_walk_mode_player_waiting_to_jump() -> void:
	cindy.assists.set_mode(Assists.Mode.WALK)
	_stand(-150)
	cindy.frozen = false
	cindy.hold_ground = true  # standing still, as at an edge
	await wait_physics_frames(150)
	assert_true(level._coconuts.is_empty())


func test_level_one_wears_the_meadow_art_and_its_platform_is_still_there() -> void:
	var meadow: Level = load("res://game/levels/level_01.tscn").instantiate()
	meadow.auto_spawn = false
	add_child_autofree(meadow)
	var pieces := meadow.get_children().filter(func(n: Node) -> bool: return n is GroundSkin.Ground)
	assert_eq((meadow.get_node("Ground") as TileMapLayer).modulate.a, 0.0)
	var planks := 0
	for piece: GroundSkin.Ground in pieces:
		for length: int in piece.planks.values():
			planks += length
	assert_eq(planks, 3)

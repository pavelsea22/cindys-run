extends GutTest
## Checkpoints, the exit and the pull-along bubble, in the real Level 1.

var level: Level
var cindy: PlayerController
var bear: PlayerController


func before_each() -> void:
	level = load("res://game/levels/level_01.tscn").instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	cindy = level.spawn_player(0, InputSource.new())
	bear = level.spawn_player(1, InputSource.new())
	await wait_physics_frames(5)


func _put(p: PlayerController, node: Node2D) -> void:
	p.global_position = node.global_position + Vector2(0, -PlayerController.HITBOX.y / 2.0)


func test_checkpoint_is_shared_by_both_players() -> void:
	var cp: Checkpoint = level.get_node("Checkpoint1")
	_put(cindy, cp)
	await wait_physics_frames(5)
	assert_eq(level.checkpoint, cp)
	assert_true(cp.active)
	assert_eq(bear.spawn_position, cp.respawn_position(), "Baby Bear respawns at Cindy's checkpoint")


func test_falling_respawns_at_the_checkpoint() -> void:
	var cp: Checkpoint = level.get_node("Checkpoint1")
	_put(cindy, cp)
	await wait_physics_frames(5)
	bear.global_position = Vector2(bear.global_position.x, bear.kill_y + 10)
	await wait_physics_frames(2)
	assert_almost_eq(bear.global_position.x, cp.respawn_position().x, 40.0)


func test_falling_puts_up_a_tombstone_where_they_last_stood() -> void:
	var stood_at := cindy.global_position + Vector2(0, PlayerController.HITBOX.y / 2.0)
	assert_true(cindy.is_on_floor(), "standing at the spawn")
	cindy.global_position = Vector2(cindy.global_position.x + 200, cindy.kill_y + 10)
	await wait_physics_frames(2)
	var stone := level.get_node_or_null("Tombstone_cindy") as Tombstone
	assert_not_null(stone, "a tombstone popped up")
	assert_eq(stone.display_name, "Cindy")
	assert_almost_eq(stone.position.x, stood_at.x, 1.0)
	assert_almost_eq(stone.position.y, stood_at.y, 1.0)
	assert_null(level.get_node_or_null("Tombstone_baby_bear"), "only for the one who fell")


func test_falling_again_moves_the_tombstone() -> void:
	cindy.global_position.y = cindy.kill_y + 10
	await wait_physics_frames(10)
	cindy.global_position.y = cindy.kill_y + 10
	await wait_physics_frames(2)
	var stones := level.get_children().filter(func(n: Node) -> bool: return n is Tombstone and not n.is_queued_for_deletion())
	assert_eq(stones.size(), 1)


func test_tombstone_goes_away() -> void:
	cindy.global_position.y = cindy.kill_y + 10
	await wait_physics_frames(2)
	var stone := level.get_node("Tombstone_cindy")
	stone.age = Tombstone.LIFETIME - 0.01
	await wait_frames(3)
	assert_false(is_instance_valid(stone))


func test_easy_mode_respawns_next_to_partner() -> void:
	bear.assists.enabled = true
	cindy.global_position = level.get_node("Checkpoint2").global_position + Vector2(0, -14)
	await wait_physics_frames(10)
	bear.global_position = Vector2(bear.global_position.x, bear.kill_y + 10)
	await wait_physics_frames(2)
	assert_almost_eq(bear.global_position.x, cindy.global_position.x, 4.0)


func test_exit_needs_both_players() -> void:
	var exit: LevelExit = level.get_node("Exit")
	_put(cindy, exit)
	await wait_physics_frames(10)
	assert_false(level.is_complete, "one player at the door is not enough")
	assert_string_contains(level._waiting_at_exit(), "waiting for Baby Bear")
	_put(bear, exit)
	await wait_physics_frames(10)
	assert_true(level.is_complete)


func test_single_player_completes_alone() -> void:
	level.remove_player(bear)
	await wait_physics_frames(1)
	_put(cindy, level.get_node("Exit"))
	await wait_physics_frames(10)
	assert_true(level.is_complete)


func test_player_left_far_behind_bubbles_to_partner() -> void:
	# Bear far ahead on the final plateau; Cindy at the start.
	_put(bear, level.get_node("Exit"))
	bear.global_position.x -= 200
	await wait_physics_frames(45)  # past the 0.5 s delay
	assert_true(cindy.is_bubbled(), "Cindy should become a bubble")
	var popped := false
	for i in 600:
		await wait_physics_frames(1)
		if not cindy.is_bubbled():
			popped = true
			break
	assert_true(popped, "the bubble should reach Baby Bear and pop")
	assert_almost_eq(cindy.global_position.distance_to(bear.global_position), 0.0, 40.0)


func test_completion_card_stays_inside_narrow_and_wide_screens() -> void:
	var exit: LevelExit = level.get_node("Exit")
	_put(cindy, exit)
	_put(bear, exit)
	await wait_physics_frames(10)
	var card: MessageCard = level._banner
	assert_true(card.visible)
	for area in [Vector2(390, 844), Vector2(844, 390), Vector2(1920, 1080)]:
		card.layout_in(area)
		await wait_frames(2)
		var rect := Rect2(card.position, card.size)
		assert_true(Rect2(Vector2.ZERO, area).grow(-4).encloses(rect),
			"card %s should fit inside %s with a margin" % [rect, area])
		assert_lt(rect.size.y, area.y * 0.5, "card should be compact, not stretched")


func test_finishing_a_level_leads_to_the_next() -> void:
	assert_eq(Level.after_completing("res://game/levels/level_01.tscn"), "res://game/levels/level_02.tscn")
	assert_eq(Level.after_completing("res://game/levels/level_02.tscn"), "res://game/levels/level_03.tscn")
	assert_eq(Level.after_completing("res://game/levels/level_03.tscn"), "res://game/levels/level_04.tscn")
	assert_eq(Level.after_completing("res://game/levels/level_04.tscn"), "res://game/levels/level_01.tscn")
	assert_eq(Level.after_completing("res://game/levels/carrot_lab.tscn"), "res://game/levels/carrot_lab.tscn")


func test_level_one_card_points_to_level_two() -> void:
	_put(cindy, level.get_node("Exit"))
	_put(bear, level.get_node("Exit"))
	await wait_physics_frames(10)
	assert_string_contains(level._banner._detail.text, "Level 2")


func test_last_level_card_celebrates() -> void:
	var last: Level = load(Level.LEVELS[-1]).instantiate()
	last.auto_spawn = false
	add_child_autofree(last)
	var p := last.spawn_player(0, InputSource.new())
	await wait_physics_frames(3)
	last.get_node("Exit").reveal()  # the door behind the gorilla
	await wait_physics_frames(100)
	p.global_position = last.get_node("Exit").global_position + Vector2(0, -14)
	await wait_physics_frames(10)
	assert_eq(last._banner._title.text, "You did it!")


func test_walk_mode_players_stay_put_after_finishing() -> void:
	cindy.assists.set_mode(Assists.Mode.WALK)
	bear.assists.set_mode(Assists.Mode.WALK)
	var exit: LevelExit = level.get_node("Exit")
	_put(cindy, exit)
	_put(bear, exit)
	await wait_physics_frames(10)
	assert_true(level.is_complete)
	var cindy_x := cindy.global_position.x
	var bear_x := bear.global_position.x
	await wait_physics_frames(90)
	assert_almost_eq(cindy.global_position.x, cindy_x, 2.0, "Cindy shouldn't walk away from the door")
	assert_almost_eq(bear.global_position.x, bear_x, 2.0, "Baby Bear shouldn't walk away from the door")


## Player 2's keys, scripted: holds jump while `jump` is set, steers with `x`.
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


func _with_p2_keys() -> FakeKeys:
	level.remove_player(bear)
	await wait_physics_frames(1)
	var keys := FakeKeys.new()
	level._p2_source = keys
	return keys


func test_player_two_joins_early_in_the_level() -> void:
	var keys := await _with_p2_keys()
	keys.jump = true
	await wait_physics_frames(3)
	assert_eq(level.players.size(), 2, "Baby Bear joined")


func test_player_two_cannot_join_later() -> void:
	var keys := await _with_p2_keys()
	level.elapsed = Level.JOIN_SECONDS + 1.0
	keys.jump = true
	await wait_physics_frames(5)
	assert_eq(level.players.size(), 1, "too late to join with a key press")

extends GutTest
## Throwing carrots and honey at snakes (Level 2) and monkeys (Level 4).

var level: Level
var cindy: PlayerController


func _load(path: String) -> void:
	level = load(path).instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	cindy = level.spawn_player(0, InputSource.new())


## Stands `p` on the floor `offset` px to the side of an enemy whose floor is `drop` below it.
func _stand(p: PlayerController, enemy: Node2D, offset: float, drop: float = 0.0) -> void:
	p.global_position = enemy.global_position + Vector2(offset, drop - PlayerController.HITBOX.y / 2.0)
	p.reset_physics_interpolation()


## Holds throw (without moving) while facing `direction`.
func _throw(p: PlayerController, direction: int = 1) -> void:
	p._look.facing = direction
	var frames: Array[InputFrame] = []
	for i in 10:
		frames.append(InputFrame.make(0, false, false, 0, true))
	p.input_source = ReplayInputSource.from_frames(frames)


func test_range_is_a_box_that_reaches_up_to_monkeys() -> void:
	var t: ThrowTuning = load(EnemyThrows.TUNING_PATH)
	assert_true(EnemyThrows.in_range(Vector2.ZERO, Vector2(200, -150), t))
	assert_false(EnemyThrows.in_range(Vector2.ZERO, Vector2(t.range_x + 1, 0), t))
	assert_false(EnemyThrows.in_range(Vector2.ZERO, Vector2(0, -t.range_up - 1), t))


func test_a_carrot_arcs_over_and_kills_a_snake() -> void:
	_load("res://game/levels/level_02.tscn")
	var snake: Snake = level.get_node("Snake2")
	_stand(cindy, snake, -120)
	await wait_physics_frames(3)
	_throw(cindy)
	await wait_physics_frames(2)
	assert_eq(level._throws.carrots.size(), 1)
	var carrot := level._throws.carrots[0]
	var start_y := carrot.position.y
	var highest := start_y
	for i in 60:
		if not is_instance_valid(carrot):
			break
		highest = minf(highest, carrot.position.y)
		await wait_physics_frames(1)
	assert_lt(highest, start_y - 10.0, "went up before coming down")
	assert_true(snake.dead)


func test_baby_bear_throws_honey() -> void:
	_load("res://game/levels/level_02.tscn")
	var snake: Snake = level.get_node("Snake2")
	var bear := level.spawn_player(1, InputSource.new(), CharacterDef.baby_bear())
	_stand(bear, snake, -120)
	await wait_physics_frames(3)
	_throw(bear)
	await wait_physics_frames(2)
	assert_true(level._throws.carrots[0].honey)
	await wait_physics_frames(60)
	assert_true(snake.dead)


func test_a_carrot_knocks_a_monkey_out_of_its_tree() -> void:
	_load("res://game/levels/level_04.tscn")
	var monkey: Monkey = level.get_node("Monkey1")
	_stand(cindy, monkey, -150, monkey.perch_height)
	await wait_physics_frames(3)
	_throw(cindy)
	await wait_physics_frames(60)
	assert_true(monkey.dead)
	assert_false(monkey.can_reach(cindy.global_position), "no more coconuts")


func test_no_throw_with_nothing_in_range() -> void:
	_load("res://game/levels/level_02.tscn")
	_stand(cindy, level.get_node("Snake2"), -400)
	await wait_physics_frames(3)
	_throw(cindy)
	await wait_physics_frames(3)
	assert_eq(level._throws.carrots.size(), 0)


func test_with_her_back_turned_it_flies_the_other_way() -> void:
	_load("res://game/levels/level_02.tscn")
	var snake: Snake = level.get_node("Snake2")
	_stand(cindy, snake, -120)
	await wait_physics_frames(3)
	_throw(cindy, -1)
	await wait_physics_frames(2)
	assert_true(level._throws.carrots[0].loose)
	assert_lt(level._throws.carrots[0].velocity.x, 0.0)
	await wait_physics_frames(60)
	assert_false(snake.dead)


func test_walk_mode_throws_by_itself() -> void:
	_load("res://game/levels/level_02.tscn")
	var snake: Snake = level.get_node("Snake2")
	_stand(cindy, snake, -120)
	cindy.assists.set_mode(Assists.Mode.WALK)
	await wait_physics_frames(60)
	assert_true(snake.dead)

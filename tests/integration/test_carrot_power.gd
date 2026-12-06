extends GutTest
## Carrot power in the carrot lab, with real collision.

const T := 32.0
const WALL_LEFT_X := 15 * T  # the first 4-block wall starts at column 15
const FLOOR_Y := 15 * T - PlayerController.HITBOX.y / 2.0

var lab: Level
var tuning: CarrotPowerTuning


func before_each() -> void:
	GameSettings.reset("user://test_settings.cfg")
	lab = load("res://game/levels/carrot_lab.tscn").instantiate()
	lab.auto_spawn = false
	add_child_autofree(lab)
	tuning = load(Carrot.TUNING_PATH)


## Run right from column 12 (past the first carrot) and do one full jump at the wall.
func _run_at_wall(with_power: bool) -> PlayerController:
	var frames: Array = []
	for i in 120:
		frames.append({"x": 1.0, "jp": i == 25, "jh": i >= 25 and i < 70})
	var p := lab.spawn_player(0, ReplayInputSource.from_dicts(frames), null, Vector2(12.5 * T, FLOOR_Y))
	if with_power:
		p.give_carrot_power(tuning)
	await wait_physics_frames(120)
	return p


func test_wall_is_too_tall_without_carrot() -> void:
	var p := await _run_at_wall(false)
	assert_lt(p.global_position.x, WALL_LEFT_X, "a normal jump should not clear 4 blocks")


func test_carrot_power_clears_the_wall() -> void:
	var p := await _run_at_wall(true)
	assert_gt(p.global_position.x, WALL_LEFT_X + 2 * T, "a carrot jump should clear the wall")


func test_eating_a_carrot_gives_power_and_it_regrows() -> void:
	var p := lab.spawn_player(0, InputSource.new(), null, Vector2(3.5 * T, FLOOR_Y))
	await wait_physics_frames(3)
	var carrot: Carrot = null
	for node in lab.find_children("*", "Area2D", true, false):
		if node is Carrot:
			carrot = node
			break
	p.global_position = carrot.global_position + Vector2(0, -14)
	await wait_physics_frames(3)
	assert_false(carrot.available, "eaten")
	assert_almost_eq(p.power_time_left, tuning.duration, 0.2)
	assert_eq(p.powers.jump_height_scale, tuning.jump_height_multiplier)

	p.global_position = Vector2(3.5 * T, FLOOR_Y)  # step away so it can regrow without being eaten
	await wait_physics_frames(int(tuning.regrow_time * 60) + 5)
	assert_true(carrot.available, "grows back")
	await wait_physics_frames(int((tuning.duration - tuning.regrow_time) * 60) + 10 if tuning.duration > tuning.regrow_time else 1)
	assert_eq(p.power_time_left, 0.0, "power wears off")
	assert_true(p.powers.is_neutral())


func test_respawn_clears_power() -> void:
	var p := lab.spawn_player(0, InputSource.new(), null, Vector2(3.5 * T, FLOOR_Y))
	p.give_carrot_power(tuning)
	p.respawn()
	assert_eq(p.power_time_left, 0.0)
	assert_true(p.powers.is_neutral())

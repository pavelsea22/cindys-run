extends GutTest
## Movement rules, checked without the scene tree. Collision is simulated with a flat floor at y = 0.

const DT := 1.0 / 60.0

var tuning: MovementTuning
var assists: Assists


func before_each() -> void:
	tuning = MovementTuning.new()  # script defaults, not the .tres files, so tuning changes never break these
	assists = Assists.new()


func _grounded() -> Movement.MoveState:
	var s := Movement.MoveState.new()
	s.on_floor = true
	return s


## Steps the movement and integrates position against a flat floor at y = 0 (up is negative).
## Returns the lowest y reached (the apex).
func _simulate(s: Movement.MoveState, frames: Array, pos: Vector2 = Vector2.ZERO) -> Dictionary:
	var apex := pos.y
	for f in frames:
		Movement.step(s, f, tuning, assists, DT)
		pos += s.velocity * DT
		if pos.y >= 0.0:
			pos.y = 0.0
			s.velocity.y = 0.0
			s.on_floor = true
		else:
			s.on_floor = false
		apex = minf(apex, pos.y)
	return {"pos": pos, "apex": apex, "state": s}


func _frames(n: int, move_x: float = 0.0, held: bool = false, press_first: bool = false) -> Array:
	var out: Array = []
	for i in n:
		out.append(InputFrame.make(move_x, press_first and i == 0, held))
	return out


func test_jump_from_floor_sets_jump_velocity() -> void:
	var s := _grounded()
	Movement.step(s, InputFrame.make(0, true, true), tuning, assists, DT)
	assert_almost_eq(s.velocity.y, -tuning.jump_velocity() + tuning.gravity() * DT, 0.01)
	assert_true(s.jumping)


func test_full_jump_peaks_near_jump_height() -> void:
	var r := _simulate(_grounded(), _frames(60, 0.0, true, true))
	# Discrete steps undershoot slightly; within 4 px of 80.
	assert_almost_eq(-r.apex, tuning.jump_height, 4.0)


func test_tap_jump_is_lower_than_held_jump() -> void:
	var held := _simulate(_grounded(), _frames(60, 0.0, true, true))
	var tap_frames := [InputFrame.make(0, true, true)] + _frames(59)
	var tap := _simulate(_grounded(), tap_frames)
	assert_lt(-tap.apex, -held.apex * 0.6, "a tap should be well under a full jump")
	assert_almost_eq(-tap.apex, tuning.min_jump_height, 6.0)


func test_cannot_double_jump_in_air() -> void:
	var r := _simulate(_grounded(), _frames(10, 0.0, true, true))
	var s: Movement.MoveState = r.state
	var vy_before := s.velocity.y
	Movement.step(s, InputFrame.make(0, true, true), tuning, assists, DT)
	assert_gt(s.velocity.y, vy_before, "second press mid-air must not reset upward speed")


func test_coyote_jump_works_just_after_leaving_ledge() -> void:
	var s := _grounded()
	Movement.step(s, InputFrame.new(), tuning, assists, DT)
	s.on_floor = false  # walked off the ledge
	for i in 4:  # ~0.067 s, inside 0.10 s coyote time
		Movement.step(s, InputFrame.new(), tuning, assists, DT)
	Movement.step(s, InputFrame.make(0, true, true), tuning, assists, DT)
	assert_lt(s.velocity.y, 0.0, "jump should fire inside coyote time")


func test_coyote_expires() -> void:
	var s := _grounded()
	Movement.step(s, InputFrame.new(), tuning, assists, DT)
	s.on_floor = false
	for i in 12:  # 0.2 s, past coyote time
		Movement.step(s, InputFrame.new(), tuning, assists, DT)
	Movement.step(s, InputFrame.make(0, true, true), tuning, assists, DT)
	assert_gt(s.velocity.y, 0.0, "no jump after coyote time")


func test_easy_mode_extends_coyote_time() -> void:
	assists.enabled = true
	var s := _grounded()
	Movement.step(s, InputFrame.new(), tuning, assists, DT)
	s.on_floor = false
	for i in 9:  # 0.15 s: past normal coyote, inside easy coyote (0.20 s)
		Movement.step(s, InputFrame.new(), tuning, assists, DT)
	Movement.step(s, InputFrame.make(0, true, true), tuning, assists, DT)
	assert_lt(s.velocity.y, 0.0)


func test_buffered_jump_fires_on_landing() -> void:
	var s := Movement.MoveState.new()
	s.on_floor = false
	s.velocity.y = 200.0
	Movement.step(s, InputFrame.make(0, true, true), tuning, assists, DT)  # pressed in the air
	for i in 3:
		Movement.step(s, InputFrame.make(0, false, true), tuning, assists, DT)
	s.on_floor = true
	s.velocity.y = 0.0
	Movement.step(s, InputFrame.make(0, false, true), tuning, assists, DT)
	assert_lt(s.velocity.y, 0.0, "press 4 frames before landing should still jump")


func test_run_reaches_and_holds_run_speed() -> void:
	var s := _grounded()
	for i in 60:
		Movement.step(s, InputFrame.make(1, false, false), tuning, assists, DT)
	assert_almost_eq(s.velocity.x, tuning.run_speed, 0.01)


func test_stops_quickly_on_release() -> void:
	var s := _grounded()
	s.velocity.x = tuning.run_speed
	for i in 10:  # 1/6 s
		Movement.step(s, InputFrame.new(), tuning, assists, DT)
	assert_eq(s.velocity.x, 0.0, "default decel stops a full run in under 1/6 s")


func test_fall_speed_is_capped_and_easy_mode_falls_slower() -> void:
	var s := Movement.MoveState.new()
	for i in 120:
		Movement.step(s, InputFrame.new(), tuning, assists, DT)
	assert_almost_eq(s.velocity.y, tuning.max_fall_speed, 0.01)

	assists.enabled = true
	var e := Movement.MoveState.new()
	for i in 120:
		Movement.step(e, InputFrame.new(), tuning, assists, DT)
	assert_lt(e.velocity.y, s.velocity.y)


func test_power_jump_peaks_at_scaled_height() -> void:
	var powers := PowerUps.new()
	powers.jump_height_scale = 1.8
	var s := _grounded()
	var pos := Vector2.ZERO
	var apex := 0.0
	for i in 90:
		Movement.step(s, InputFrame.make(0, i == 0, true), tuning, assists, DT, powers)
		pos += s.velocity * DT
		if pos.y >= 0.0:
			pos.y = 0.0
			s.velocity.y = 0.0
			s.on_floor = true
		else:
			s.on_floor = false
		apex = minf(apex, pos.y)
	assert_almost_eq(-apex, tuning.jump_height * 1.8, 6.0)


func test_neutral_powers_change_nothing() -> void:
	var a := _grounded()
	var b := _grounded()
	for i in 40:
		var f := InputFrame.make(1, i == 0, i < 20)
		Movement.step(a, f, tuning, assists, DT)
		Movement.step(b, f, tuning, assists, DT, PowerUps.new())
	assert_eq(a.velocity, b.velocity)


func test_float_caps_fall_speed_only_while_jump_held() -> void:
	var powers := PowerUps.new()
	powers.float_fall_speed = 60.0
	var s := Movement.MoveState.new()
	s.velocity.y = 300.0
	Movement.step(s, InputFrame.make(0, false, true), tuning, assists, DT, powers)
	assert_eq(s.velocity.y, 60.0, "holding jump floats")
	Movement.step(s, InputFrame.new(), tuning, assists, DT, powers)
	assert_gt(s.velocity.y, 60.0, "letting go falls normally again")

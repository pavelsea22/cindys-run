class_name Movement
extends RefCounted
## Pure movement rules. No scene tree: given the state, one input frame, tuning,
## assists and dt, compute the new velocity. Collision happens afterwards in
## PlayerController via move_and_slide(). Godot's y axis points down.

const NEVER := 1.0e6


class MoveState:
	extends RefCounted
	var velocity: Vector2 = Vector2.ZERO
	## Set by the caller from is_on_floor() before each step.
	var on_floor: bool = false
	var time_since_floor: float = NEVER
	var time_since_jump_press: float = NEVER
	## True from takeoff until landing; blocks a second coyote jump.
	var jumping: bool = false


static func step(state: MoveState, input: InputFrame, tuning: MovementTuning, assists: Assists, dt: float, powers: PowerUps = null) -> void:
	var v := state.velocity
	var jump_scale := powers.jump_height_scale if powers else 1.0

	# Timers.
	if state.on_floor and v.y >= 0.0:
		state.time_since_floor = 0.0
		state.jumping = false
	else:
		state.time_since_floor += dt
	if input.jump_pressed:
		state.time_since_jump_press = 0.0
	else:
		state.time_since_jump_press += dt

	# Horizontal: accelerate toward the target speed.
	var target := input.move_x * tuning.run_speed
	var has_input := absf(input.move_x) > 0.01
	var rate: float
	if state.on_floor:
		rate = tuning.ground_accel if has_input else tuning.ground_decel
		# Turning around uses the stronger of the two, so it never feels slippery.
		if has_input and signf(target) != signf(v.x) and v.x != 0.0:
			rate = maxf(tuning.ground_accel, tuning.ground_decel)
	else:
		rate = tuning.air_accel if has_input else tuning.air_decel
	v.x = move_toward(v.x, target, rate * dt)

	# Jump: buffered press + on floor or within coyote time.
	var coyote := tuning.coyote_time + assists.coyote_bonus()
	var can_jump := state.time_since_floor <= coyote and not state.jumping
	var jumped_now := false
	if can_jump and state.time_since_jump_press <= tuning.jump_buffer_time:
		# Same gravity, higher apex: velocity grows with the square root of the height.
		v.y = -tuning.jump_velocity() * sqrt(jump_scale)
		state.jumping = true
		state.time_since_floor = NEVER
		state.time_since_jump_press = NEVER
		jumped_now = true

	# Variable height: releasing early caps the upward speed.
	var min_jump_v := tuning.min_jump_velocity() * sqrt(jump_scale)
	if state.jumping and not input.jump_held and v.y < -min_jump_v:
		v.y = -min_jump_v

	# Gravity.
	if not state.on_floor or jumped_now:
		var g := tuning.gravity()
		if v.y > 0.0:
			g *= tuning.fall_gravity_multiplier
			# Hang briefly at the top of the arc while jump is held. Applied only on the way down,
			# so jump_height stays exact.
			if v.y < tuning.apex_threshold and input.jump_held:
				g *= tuning.apex_gravity_multiplier
		v.y += g * dt
		v.y = minf(v.y, tuning.max_fall_speed * assists.fall_scale())
		# Floating (carrot power): holding jump on the way down slows the fall.
		if powers and powers.float_fall_speed > 0.0 and input.jump_held and v.y > 0.0:
			v.y = minf(v.y, powers.float_fall_speed)
	elif v.y > 0.0:
		v.y = 0.0

	state.velocity = v

class_name PlayerController
extends CharacterBody2D
## Glue between input, the pure Movement rules and Godot's collision.

signal respawned
## Emitted when the player dies (falls out of the level, or loses the dragon fight), before respawning, with the feet
## position of the last floor they stood on (where a tombstone goes).
signal died(last_floor_feet: Vector2)
## Emitted at the end of every physics tick, after collision, with the frame that was used.
signal stepped(frame: InputFrame, position: Vector2)

const HITBOX := Vector2(24, 28)
const TRAIL_LENGTH := 120
## Physics layer bits: the world is layer 1; players are on layer 2 and only collide with the world.
const WORLD_LAYER := 1
const PLAYER_LAYER := 2
## Speed of a bubble floating back to its partner, in px/s.
const BUBBLE_SPEED := 420.0
const BUBBLE_POP_DISTANCE := 20.0
## How far below the feet the walk assist still counts as ground (3 blocks).
const PROBE_DEPTH := 96.0
## Air brake: looks this far down for the platform being fallen onto (6 blocks), and this far
## past the front of the body for its edge (about the distance air drag needs to stop).
const AIR_PROBE_DEPTH := 192.0
const AIR_BRAKE_LOOKAHEAD := 24.0

var character: CharacterDef
var input_source: InputSource
var assists := Assists.new()
var state := Movement.MoveState.new()
var spawn_position := Vector2.ZERO
## Falling below this y respawns the player.
var kill_y := 1.0e6
var show_trail := true:
	set(value):
		show_trail = value
		if _trail:
			_trail.visible = value
			_trail.clear_points()

## The most recent input frame as pressed (frozen or not): debug readouts, and the level
## reads it for conversations and "press jump" after finishing.
var last_frame := InputFrame.new()
## Optional: returns where to respawn (e.g. next to the partner in easy mode). Falls back to spawn_position.
var respawn_point: Callable
## While set, the player is a bubble floating toward this node: no input, no collision.
var bubble_target: Node2D = null
## Temporary boosts (carrot power) and seconds left on them.
var powers := PowerUps.new()
var power_time_left := 0.0
## Feet position the last time the player stood on the floor.
var last_floor_feet := Vector2.ZERO
## Set when the level is complete or during a conversation: input and the walk assist don't
## move the player, so they come to rest (gravity still applies) instead of walking off.
var frozen := false
## Set during the dragon fight: the walk assist stands its ground instead of walking on, and
## the jump trail is not drawn.
var hold_ground := false
## Seconds until a player who has died respawns; meanwhile they are hidden and don't move.
var dying_left := 0.0

var _walk := AutoWalk.new()
var _look: CharacterLook
var _trail: Line2D


static func create(def: CharacterDef, source: InputSource) -> PlayerController:
	var p := PlayerController.new()
	p.character = def
	p.input_source = source
	p.name = def.display_name.replace(" ", "")
	return p


func _ready() -> void:
	collision_layer = PLAYER_LAYER
	collision_mask = WORLD_LAYER
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = HITBOX
	shape.shape = rect
	add_child(shape)

	_look = CharacterLook.new()
	_look.character = character
	_look.size = HITBOX
	add_child(_look)

	_trail = Line2D.new()
	_trail.top_level = true
	_trail.width = 2.0
	_trail.default_color = Color(character.ear_color, 0.7)
	_trail.visible = show_trail
	add_child(_trail)

	spawn_position = global_position
	last_floor_feet = global_position + Vector2(0, HITBOX.y / 2.0)


func _physics_process(dt: float) -> void:
	var frame := input_source.next_frame() if input_source else InputFrame.new()
	last_frame = frame  # what the player pressed, even when frozen (conversations read it)
	if frozen:
		frame = InputFrame.new()

	if is_dying():
		dying_left -= dt
		if dying_left <= 0.0:
			respawn()
		stepped.emit(frame, global_position)
		return

	if bubble_target != null:
		_float_bubble(dt)
		stepped.emit(frame, global_position)
		return

	if power_time_left > 0.0:
		power_time_left -= dt
		if power_time_left <= 1e-4:  # float countdowns can leave a tiny remainder
			power_time_left = 0.0
			powers.reset()
	_look.power_left = power_time_left

	if assists.walks() and not frozen:
		var brake := not is_on_floor() and velocity.y > 0.0 \
				and _ground_below(0.0, AIR_PROBE_DEPTH) \
				and not _ground_below(HITBOX.x / 2.0 + AIR_BRAKE_LOOKAHEAD, AIR_PROBE_DEPTH)
		frame = _walk.apply(frame, is_on_floor(), _ground_ahead() and not _snake_ahead(), state.jumping, brake, hold_ground)
		velocity.x = AutoWalk.launch_speed(frame, is_on_floor(), velocity.x, character.tuning.run_speed)

	state.velocity = velocity
	state.on_floor = is_on_floor()
	Movement.step(state, frame, character.tuning, assists, dt, powers)
	velocity = state.velocity
	move_and_slide()

	if absf(frame.move_x) > 0.01:
		_look.facing = 1 if frame.move_x > 0.0 else -1
	_look.easy_mode = assists.enabled
	_look.animate(dt, is_on_floor(), velocity)

	if hold_ground:
		_trail.clear_points()  # no trail in the dragon fight: jumping on the spot draws it through her
	elif show_trail:
		# Trail follows the feet, which is what you judge jump heights by.
		_trail.add_point(global_position + Vector2(0, HITBOX.y / 2.0))
		if _trail.get_point_count() > TRAIL_LENGTH:
			_trail.remove_point(0)

	if is_on_floor():
		last_floor_feet = global_position + Vector2(0, HITBOX.y / 2.0)

	if global_position.y > kill_y:
		die()

	stepped.emit(frame, global_position)


## 1 = facing right, -1 = facing left.
func facing() -> int:
	return _look.facing


## Is there ground just past the front of the body, no more than a 3-block drop below?
## (Steps down are fine to walk off; deeper drops count as pits.)
func _ground_ahead() -> bool:
	return _ground_below(HITBOX.x / 2.0 + 6.0, PROBE_DEPTH)


## A snake just ahead on the floor: the walk assist waits there for a jump, as at a pit.
func _snake_ahead() -> bool:
	return get_tree().get_nodes_in_group(Snake.GROUP).any(
			func(s: Snake) -> bool: return s.is_ahead(global_position, _walk.direction, 28.0))


## Is there anything solid in a thin column starting at the feet, `ahead` px in the walking
## direction from the center, reaching `depth` px down?
func _ground_below(ahead: float, depth: float) -> bool:
	var probe := RectangleShape2D.new()
	probe.size = Vector2(4, depth)
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = probe
	params.collision_mask = WORLD_LAYER
	params.transform = Transform2D(0.0, global_position + Vector2(_walk.direction * ahead, HITBOX.y / 2.0 + depth / 2.0))
	return not get_world_2d().direct_space_state.intersect_shape(params, 1).is_empty()


## Fell out of the level, or ran out of life in the dragon fight. With `linger`, the respawn
## waits that long (for the angel to float away).
func die(linger: float = 0.0) -> void:
	dying_left = linger
	if linger > 0.0:
		velocity = Vector2.ZERO
		visible = false
		_trail.clear_points()
	died.emit(last_floor_feet)
	if linger <= 0.0:
		respawn()


func is_dying() -> bool:
	return dying_left > 0.0


func respawn() -> void:
	var target: Vector2 = spawn_position
	if respawn_point.is_valid():
		target = respawn_point.call()
	bubble_target = null
	_look.bubbled = false
	dying_left = 0.0
	visible = true
	global_position = target
	reset_physics_interpolation()  # a teleport: don't slide from the old spot
	velocity = Vector2.ZERO
	state = Movement.MoveState.new()
	power_time_left = 0.0
	powers.reset()
	_trail.clear_points()
	respawned.emit()


## Eating a carrot: big jump and floating for a while. Eating another resets the timer.
func give_carrot_power(t: CarrotPowerTuning) -> void:
	powers.jump_height_scale = t.jump_height_multiplier
	powers.float_fall_speed = t.float_fall_speed
	power_time_left = GameSettings.carrot_duration(t.duration)


func is_bubbled() -> bool:
	return bubble_target != null


## Turns the player into a bubble that floats to `target` and pops there.
func enter_bubble(target: Node2D) -> void:
	bubble_target = target
	velocity = Vector2.ZERO
	_look.bubbled = true
	_trail.clear_points()


func _float_bubble(dt: float) -> void:
	if not is_instance_valid(bubble_target):
		bubble_target = null
		_look.bubbled = false
		return
	var goal := bubble_target.global_position
	global_position = global_position.move_toward(goal, BUBBLE_SPEED * dt)
	if global_position.distance_to(goal) <= BUBBLE_POP_DISTANCE:
		# Pop on top of the partner: a spot we know is free of walls.
		global_position = goal
		bubble_target = null
		_look.bubbled = false
		velocity = Vector2.ZERO
		state = Movement.MoveState.new()

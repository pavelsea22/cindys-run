class_name PlayerController
extends CharacterBody2D
## Glue between input, the pure Movement rules and Godot's collision.

signal respawned
## Emitted at the end of every physics tick, after collision, with the frame that was used.
signal stepped(frame: InputFrame, position: Vector2)

const HITBOX := Vector2(24, 28)
const TRAIL_LENGTH := 120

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

## The most recent input frame, for debug readouts.
var last_frame := InputFrame.new()

var _look: PlaceholderLook
var _trail: Line2D


static func create(def: CharacterDef, source: InputSource) -> PlayerController:
	var p := PlayerController.new()
	p.character = def
	p.input_source = source
	p.name = def.display_name.replace(" ", "")
	return p


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = HITBOX
	shape.shape = rect
	add_child(shape)

	_look = PlaceholderLook.new()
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


func _physics_process(dt: float) -> void:
	var frame := input_source.next_frame() if input_source else InputFrame.new()
	last_frame = frame

	state.velocity = velocity
	state.on_floor = is_on_floor()
	Movement.step(state, frame, character.tuning, assists, dt)
	velocity = state.velocity
	move_and_slide()

	if absf(frame.move_x) > 0.01:
		_look.facing = 1 if frame.move_x > 0.0 else -1
	_look.easy_mode = assists.enabled

	if show_trail:
		# Trail follows the feet, which is what you judge jump heights by.
		_trail.add_point(global_position + Vector2(0, HITBOX.y / 2.0))
		if _trail.get_point_count() > TRAIL_LENGTH:
			_trail.remove_point(0)

	if global_position.y > kill_y:
		respawn()

	stepped.emit(frame, global_position)


func respawn() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	state = Movement.MoveState.new()
	_trail.clear_points()
	respawned.emit()

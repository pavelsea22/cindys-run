class_name DeviceInputSource
extends InputSource
## Reads one keyboard half plus one gamepad, merged.
## Player 1: A/D to move, W or Space to jump, gamepad 0.
## Player 2: arrow keys to move, Up (or Enter) to jump, gamepad 1.
## W/S and Up/Down also give move_y, for picking answers in conversations.
## Throw (dragon fight): F for player 1, / for player 2, or gamepad X.

const STICK_DEADZONE := 0.3

var left_key: Key
var right_key: Key
var up_key: Key
var down_key: Key
var jump_keys: Array[Key] = []
var throw_key: Key
var joy_device: int

var _jump_was_held := false


static func for_player(index: int) -> DeviceInputSource:
	var src := DeviceInputSource.new()
	if index == 0:
		src.left_key = KEY_A
		src.right_key = KEY_D
		src.up_key = KEY_W
		src.down_key = KEY_S
		src.jump_keys = [KEY_W, KEY_SPACE]
		src.throw_key = KEY_F
	else:
		src.left_key = KEY_LEFT
		src.right_key = KEY_RIGHT
		src.up_key = KEY_UP
		src.down_key = KEY_DOWN
		src.jump_keys = [KEY_UP, KEY_ENTER, KEY_KP_ENTER]
		src.throw_key = KEY_SLASH
	src.joy_device = index
	return src


func next_frame() -> InputFrame:
	var x := 0.0
	if Input.is_physical_key_pressed(left_key):
		x -= 1.0
	if Input.is_physical_key_pressed(right_key):
		x += 1.0

	var stick := Input.get_joy_axis(joy_device, JOY_AXIS_LEFT_X)
	if absf(stick) > STICK_DEADZONE:
		x += stick
	if Input.is_joy_button_pressed(joy_device, JOY_BUTTON_DPAD_LEFT):
		x -= 1.0
	if Input.is_joy_button_pressed(joy_device, JOY_BUTTON_DPAD_RIGHT):
		x += 1.0

	var y := 0.0
	if Input.is_physical_key_pressed(up_key) or Input.is_joy_button_pressed(joy_device, JOY_BUTTON_DPAD_UP):
		y -= 1.0
	if Input.is_physical_key_pressed(down_key) or Input.is_joy_button_pressed(joy_device, JOY_BUTTON_DPAD_DOWN):
		y += 1.0
	var stick_y := Input.get_joy_axis(joy_device, JOY_AXIS_LEFT_Y)
	if absf(stick_y) > STICK_DEADZONE:
		y += stick_y

	var held := Input.is_joy_button_pressed(joy_device, JOY_BUTTON_A)
	for key in jump_keys:
		held = held or Input.is_physical_key_pressed(key)

	var pressed := held and not _jump_was_held
	_jump_was_held = held
	var throwing := Input.is_physical_key_pressed(throw_key) or Input.is_joy_button_pressed(joy_device, JOY_BUTTON_X)
	return InputFrame.make(x, pressed, held, y, throwing)


func is_active() -> bool:
	return _jump_was_held

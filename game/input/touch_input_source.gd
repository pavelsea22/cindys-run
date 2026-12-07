class_name TouchInputSource
extends InputSource
## One player's input from the on-screen touch buttons.

var touch: TouchState
var player: int
var _jump_was_held := false


static func create(p_touch: TouchState, p_player: int) -> TouchInputSource:
	var src := TouchInputSource.new()
	src.touch = p_touch
	src.player = p_player
	return src


func next_frame() -> InputFrame:
	var held := touch.is_held(player, TouchState.Kind.JUMP)
	var pressed := held and not _jump_was_held
	_jump_was_held = held
	return InputFrame.make(touch.move_x(player), pressed, held, 0.0, touch.is_held(player, TouchState.Kind.THROW))


func is_active() -> bool:
	return _jump_was_held

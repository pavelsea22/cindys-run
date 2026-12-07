class_name MergedInputSource
extends InputSource
## Combines several sources for one player (e.g. keyboard/gamepad and touch buttons):
## directions add up, jump is held if any source holds it.

var sources: Array[InputSource] = []
var _jump_was_held := false


static func of(p_sources: Array[InputSource]) -> MergedInputSource:
	var m := MergedInputSource.new()
	m.sources = p_sources
	return m


func next_frame() -> InputFrame:
	var x := 0.0
	var y := 0.0
	var held := false
	var throwing := false
	for s in sources:
		var f := s.next_frame()
		x += f.move_x
		y += f.move_y
		held = held or f.jump_held
		throwing = throwing or f.throw_held
	# The jump edge is recomputed from the merged hold, so two sources can't double-press.
	var pressed := held and not _jump_was_held
	_jump_was_held = held
	return InputFrame.make(x, pressed, held, y, throwing)


func is_active() -> bool:
	return _jump_was_held

class_name ReplayInputSource
extends InputSource
## Plays back recorded frames, then idles (no input) once they run out.

var frames: Array[InputFrame] = []
var _index := 0


static func from_dicts(dicts: Array) -> ReplayInputSource:
	var src := ReplayInputSource.new()
	for d in dicts:
		src.frames.append(InputFrame.from_dict(d))
	return src


static func from_frames(p_frames: Array[InputFrame]) -> ReplayInputSource:
	var src := ReplayInputSource.new()
	src.frames = p_frames
	return src


func next_frame() -> InputFrame:
	if _index >= frames.size():
		return InputFrame.new()
	var frame := frames[_index]
	_index += 1
	return frame


func is_finished() -> bool:
	return _index >= frames.size()

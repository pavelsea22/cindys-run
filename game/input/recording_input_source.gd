class_name RecordingInputSource
extends InputSource
## Wraps another source and records every frame it passes through.
## For the first `settle_ticks` ticks it passes nothing (players stand still), so every
## recording starts from the same resting state.

var inner: InputSource
var settle_left: int
var frames: Array[InputFrame] = []


static func wrap(p_inner: InputSource, p_settle_ticks: int) -> RecordingInputSource:
	var src := RecordingInputSource.new()
	src.inner = p_inner
	src.settle_left = p_settle_ticks
	return src


func next_frame() -> InputFrame:
	# Always poll the inner source so its pressed/held edges stay in sync.
	var frame := inner.next_frame()
	if settle_left > 0:
		settle_left -= 1
		return InputFrame.new()
	frames.append(frame)
	return frame


func is_active() -> bool:
	return inner.is_active()

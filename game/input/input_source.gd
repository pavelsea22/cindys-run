class_name InputSource
extends RefCounted
## Produces one InputFrame per physics tick for one player.
## Subclasses: DeviceInputSource (keyboard/gamepad), ReplayInputSource (recorded frames).


## Called exactly once per physics tick.
func next_frame() -> InputFrame:
	return InputFrame.new()


## True if this source saw any activity this tick (used for "press jump to join").
func is_active() -> bool:
	return false

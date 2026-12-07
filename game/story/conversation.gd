class_name Conversation
extends RefCounted
## Plays a Dialogue from the players' input frames, so it works with every controller,
## touch buttons, replays and test bots: up / down (W / S, arrows, D-pad) or left / right
## moves the highlight among the answers; jump picks it (or goes on after Piggy speaks).
## W and Up are jump keys too, so a jump pressed with up / down only moves: Space, Enter,
## gamepad A and the touch jump button pick. Either player can do it. Pure, unit tested.

## Ticks a new line ignores input, so a jump that was meant for the last line (or a
## mashed button) doesn't skip one unread.
const INPUT_DELAY_TICKS := 15
## Stick or keys past this count as left / right.
const DIRECTION_THRESHOLD := 0.5

var dialogue: Dialogue
## Which of dialogue.options() is highlighted.
var highlight := 0
var _ticks := 0
var _prev_dir: Array[int] = []
var _prev_dir_y: Array[int] = []


static func create(d: Dialogue) -> Conversation:
	var c := Conversation.new()
	c.dialogue = d
	return c


## Starts from the top. frames: each player's current frame, so a direction already held
## when the conversation starts doesn't move the highlight.
func begin(frames: Array) -> void:
	dialogue.start()
	_new_line()
	_remember(frames)


## One physics tick, with each player's frame for that tick.
func step(frames: Array) -> void:
	_ticks += 1
	var move := 0
	var confirm := false
	for i in frames.size():
		var f: InputFrame = frames[i]
		var dir := _dir(f)
		var prev := _prev_dir[i] if i < _prev_dir.size() else 0
		if dir != 0 and dir != prev:
			move = dir
		var dir_y := _dir_y(f)
		var prev_y := _prev_dir_y[i] if i < _prev_dir_y.size() else 0
		if dir_y != 0 and dir_y != prev_y:
			move = dir_y  # down goes to the next answer, like right
		# W / Up are jump keys too: a jump with up / down held is a step, not a pick.
		confirm = confirm or (f.jump_pressed and dir_y == 0)
	_remember(frames)
	if not is_ready() or is_over():
		return
	if dialogue.is_choice() and move != 0:
		highlight = wrapi(highlight + move, 0, dialogue.options().size())
	if confirm:
		if dialogue.is_choice():
			pick(highlight)
		else:
			tap()


## Picks an answer directly (tapping it on screen). Ignored while the line is new.
func pick(index: int) -> void:
	if is_ready() and dialogue.is_choice():
		dialogue.choose(index)
		_new_line()


## Goes on after Piggy speaks (tapping the bubble). Ignored while the line is new.
func tap() -> void:
	if is_ready() and not dialogue.is_choice():
		dialogue.advance()
		_new_line()


func is_ready() -> bool:
	return _ticks > INPUT_DELAY_TICKS


func is_over() -> bool:
	return dialogue.is_over()


func _new_line() -> void:
	_ticks = 0
	highlight = 0


func _remember(frames: Array) -> void:
	_prev_dir.clear()
	_prev_dir_y.clear()
	for f in frames:
		_prev_dir.append(_dir(f))
		_prev_dir_y.append(_dir_y(f))


static func _dir_y(f: InputFrame) -> int:
	if f == null:
		return 0
	if f.move_y > DIRECTION_THRESHOLD:
		return 1
	if f.move_y < -DIRECTION_THRESHOLD:
		return -1
	return 0


static func _dir(f: InputFrame) -> int:
	if f == null:
		return 0
	if f.move_x > DIRECTION_THRESHOLD:
		return 1
	if f.move_x < -DIRECTION_THRESHOLD:
		return -1
	return 0

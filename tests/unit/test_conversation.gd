extends GutTest
## Conversation: playing a dialogue from input frames (left / right / jump).

const SCRIPT := {
	"start": "hi",
	"lines": {
		"hi": {"piggy": "Stop!", "next": "ask"},
		"ask": {"choices": [
			{"say": "A", "next": "a"},
			{"say": "B", "next": "b"},
			{"say": "C", "next": "@pass"},
		]},
		"a": {"piggy": "You said A", "next": "ask"},
		"b": {"piggy": "You said B", "next": "ask"},
	},
}

var talk: Conversation


func before_each() -> void:
	talk = Conversation.create(Dialogue.from_data(SCRIPT))
	talk.begin([InputFrame.new()])


func _wait() -> void:
	for i in Conversation.INPUT_DELAY_TICKS:
		talk.step([InputFrame.new()])


func _jump() -> void:
	talk.step([InputFrame.make(0.0, true, true)])


func _dir(x: float) -> void:
	talk.step([InputFrame.make(x, false, false)])


func test_jump_too_soon_is_ignored() -> void:
	_jump()
	assert_eq(talk.dialogue.current, "hi", "a jump right away shouldn't skip the line")
	_wait()
	_jump()
	assert_true(talk.dialogue.is_choice())


func test_right_moves_the_highlight_once_per_press() -> void:
	_wait()
	_jump()
	_wait()
	_dir(1.0)
	_dir(1.0)  # still held: no second step
	assert_eq(talk.highlight, 1)
	_dir(0.0)
	_dir(1.0)
	assert_eq(talk.highlight, 2)
	_dir(0.0)
	_dir(-1.0)
	assert_eq(talk.highlight, 1)


func test_highlight_wraps_around() -> void:
	_wait()
	_jump()
	_wait()
	_dir(-1.0)
	assert_eq(talk.highlight, 2)


func test_jump_picks_the_highlighted_answer() -> void:
	_wait()
	_jump()
	_wait()
	_dir(1.0)
	_dir(0.0)
	_jump()
	assert_eq(talk.dialogue.text(), "You said B")
	assert_eq(talk.highlight, 0, "a new line starts at the top")


func test_direction_held_when_it_starts_does_not_count() -> void:
	talk = Conversation.create(Dialogue.from_data(SCRIPT))
	talk.begin([InputFrame.make(1.0, false, false)])  # running right into Piggy
	for i in Conversation.INPUT_DELAY_TICKS:
		talk.step([InputFrame.make(1.0, false, false)])
	talk.step([InputFrame.make(1.0, true, true)])
	for i in Conversation.INPUT_DELAY_TICKS:
		talk.step([InputFrame.make(1.0, false, false)])
	assert_true(talk.dialogue.is_choice())
	assert_eq(talk.highlight, 0)


func test_either_player_can_answer() -> void:
	talk = Conversation.create(Dialogue.from_data(SCRIPT))
	talk.begin([InputFrame.new(), InputFrame.new()])
	for i in Conversation.INPUT_DELAY_TICKS:
		talk.step([InputFrame.new(), InputFrame.new()])
	talk.step([InputFrame.new(), InputFrame.make(0.0, true, true)])
	assert_true(talk.dialogue.is_choice(), "player 2's jump went on")


func test_tapping_an_answer_picks_it() -> void:
	talk.tap()
	assert_eq(talk.dialogue.current, "hi", "too soon")
	_wait()
	talk.step([InputFrame.new()])
	talk.tap()
	_wait()
	talk.step([InputFrame.new()])
	talk.pick(2)
	assert_true(talk.is_over())
	assert_eq(talk.dialogue.outcome, Dialogue.PASS)


func _vert(y: float, jump := false) -> void:
	talk.step([InputFrame.make(0.0, jump, jump, y)])


func test_down_and_up_move_the_highlight() -> void:
	_wait()
	_jump()
	_wait()
	_vert(1.0)
	assert_eq(talk.highlight, 1, "down")
	_vert(0.0)
	_vert(1.0)
	assert_eq(talk.highlight, 2)
	_vert(0.0)
	_vert(-1.0)
	assert_eq(talk.highlight, 1, "up")


func test_w_or_up_arrow_moves_and_does_not_pick() -> void:
	# W and Up are jump keys as well: they arrive as up + jump pressed.
	_wait()
	_jump()
	_wait()
	_vert(1.0)
	_vert(0.0)
	_vert(-1.0, true)
	assert_true(talk.dialogue.is_choice(), "still choosing")
	assert_eq(talk.highlight, 0)
	_vert(0.0)
	talk.step([InputFrame.make(0.0, true, true)])  # Space / Enter / gamepad A
	assert_eq(talk.dialogue.text(), "You said A")

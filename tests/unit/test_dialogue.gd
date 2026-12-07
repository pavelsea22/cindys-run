extends GutTest
## Dialogue: the conversation script format, and Piggy's actual script.

const SCRIPT := {
	"start": "hi",
	"lines": {
		"hi": {"piggy": "Stop!", "next": "ask"},
		"ask": {"choices": [
			{"say": "Why?", "next": "why", "once": true},
			{"say": "Let me pass", "next": "@pass"},
		]},
		"why": {"piggy": "Monster.", "next": "ask"},
	},
}


func test_spoken_lines_go_on_to_the_next() -> void:
	var d := Dialogue.from_data(SCRIPT)
	d.start()
	assert_false(d.is_choice())
	assert_eq(d.text(), "Stop!")
	d.advance()
	assert_true(d.is_choice())
	assert_eq(d.options(), PackedStringArray(["Why?", "Let me pass"]))


func test_answered_question_disappears() -> void:
	var d := Dialogue.from_data(SCRIPT)
	d.start()
	d.advance()
	d.choose(0)
	assert_eq(d.text(), "Monster.")
	d.advance()
	assert_eq(d.options(), PackedStringArray(["Let me pass"]))


func test_pass_ends_it() -> void:
	var d := Dialogue.from_data(SCRIPT)
	d.start()
	d.advance()
	d.choose(1)
	assert_true(d.is_over())
	assert_eq(d.outcome, Dialogue.PASS)


func test_problems_finds_broken_links() -> void:
	var broken := {"start": "x", "lines": {"x": {"piggy": "hi", "next": "nowhere"}, "y": {}}}
	var probs := Dialogue.problems(broken)
	assert_eq(probs.size(), 2, str(probs))


func test_piggy_script_has_no_mistakes() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Piggy.DIALOGUE_PATH))
	assert_eq(Dialogue.problems(data), PackedStringArray())


func test_piggy_warns_about_the_monster_first() -> void:
	var d := Dialogue.load_file(Piggy.DIALOGUE_PATH)
	d.start()
	var said := ""
	while not d.is_choice():
		said += d.text() + " "
		d.advance()
	assert_string_contains(said, "Monster")
	assert_gt(d.options().size(), 2, "some questions to ask")


## One button means always the first answer: questions must run out and lead to passing.
func test_always_first_answer_gets_past_piggy() -> void:
	var d := Dialogue.load_file(Piggy.DIALOGUE_PATH)
	d.start()
	var steps := 0
	var questions := 0
	while not d.is_over() and steps < 100:
		if d.is_choice():
			if d.options().size() > 2:
				questions += 1
			d.choose(0)
		else:
			d.advance()
		steps += 1
	assert_eq(d.outcome, Dialogue.PASS)
	assert_gt(questions, 0, "asked at least one question on the way")


func test_every_answer_can_still_reach_the_end() -> void:
	# Whatever the player picks first, picking "first" afterwards still gets there.
	var d0 := Dialogue.load_file(Piggy.DIALOGUE_PATH)
	d0.start()
	while not d0.is_choice():
		d0.advance()
	for pick in d0.options().size():
		var d := Dialogue.load_file(Piggy.DIALOGUE_PATH)
		d.start()
		while not d.is_choice():
			d.advance()
		d.choose(pick)
		var steps := 0
		while not d.is_over() and steps < 100:
			if d.is_choice():
				d.choose(0)
			else:
				d.advance()
			steps += 1
		assert_eq(d.outcome, Dialogue.PASS, "after answer %d" % pick)

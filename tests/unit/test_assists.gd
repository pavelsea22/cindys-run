extends GutTest


func test_modes_cycle_normal_easy_walk() -> void:
	assert_eq(Assists.next_mode(Assists.Mode.NORMAL), Assists.Mode.EASY)
	assert_eq(Assists.next_mode(Assists.Mode.EASY), Assists.Mode.WALK)
	assert_eq(Assists.next_mode(Assists.Mode.WALK), Assists.Mode.NORMAL)


func test_set_mode_sets_the_flags() -> void:
	var a := Assists.new()
	a.set_mode(Assists.Mode.WALK)
	assert_true(a.enabled)
	assert_true(a.walks())
	a.set_mode(Assists.Mode.EASY)
	assert_true(a.enabled)
	assert_false(a.walks())
	assert_eq(a.mode(), Assists.Mode.EASY)
	a.set_mode(Assists.Mode.NORMAL)
	assert_false(a.enabled)


func test_easy_button_labels() -> void:
	assert_eq(TouchControls.easy_button_text(0, Assists.Mode.WALK, false), "Walk")
	assert_eq(TouchControls.easy_button_text(0, Assists.Mode.NORMAL, true), "Cindy: Normal")
	assert_eq(TouchControls.easy_button_text(1, Assists.Mode.EASY, true), "Bear: Easy")

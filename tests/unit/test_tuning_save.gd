extends GutTest

const PATH := "user://test_tuning_save.tres"


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_save_writes_every_value_even_defaults() -> void:
	var t := MovementTuning.new()
	t.run_speed = 150.0  # one changed value; the rest stay at their defaults
	assert_eq(t.save_explicit(PATH), OK)
	var text := FileAccess.get_file_as_string(PATH)
	for name in Replay.tuning_snapshot(t):
		assert_string_contains(text, "\n%s = " % name)
	assert_string_contains(text, "run_speed = 150.0")


func test_saved_file_loads_back_with_same_values() -> void:
	var t := MovementTuning.new()
	t.jump_height = 96.0
	t.coyote_time = 0.15
	t.save_explicit(PATH)
	var back := ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as MovementTuning
	assert_not_null(back)
	assert_eq(Replay.tuning_snapshot(back), Replay.tuning_snapshot(t))

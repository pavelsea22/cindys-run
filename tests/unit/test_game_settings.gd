extends GutTest

const PATH := "user://test_settings.cfg"


func before_each() -> void:
	DirAccess.remove_absolute(PATH)
	GameSettings.reset(PATH)


func after_each() -> void:
	DirAccess.remove_absolute(PATH)
	GameSettings.reset(PATH)


func test_carrot_uses_the_tuning_default_until_chosen() -> void:
	assert_eq(GameSettings.carrot_duration(6.0), 6.0)
	GameSettings.carrot_seconds = 15
	assert_eq(GameSettings.carrot_duration(6.0), 15.0)


func test_carrot_steps_one_second_between_3_and_15() -> void:
	assert_eq(GameSettings.step_carrot(6.0, 1), 7)
	assert_eq(GameSettings.step_carrot(6.0, -1), 5)
	assert_eq(GameSettings.step_carrot(15.0, 1), 15)
	assert_eq(GameSettings.step_carrot(3.0, -1), 3)
	assert_eq(GameSettings.step_carrot(1.5, 1), 3, "an odd tuning value snaps into range")


func test_settings_are_remembered() -> void:
	GameSettings.carrot_seconds = 15
	GameSettings.easy_modes[0] = Assists.Mode.WALK
	GameSettings.save()
	GameSettings.reset(PATH, true)
	assert_eq(GameSettings.carrot_seconds, 0)
	GameSettings.load_once()
	assert_eq(GameSettings.carrot_seconds, 15)
	assert_eq(GameSettings.easy_modes, [Assists.Mode.WALK, Assists.Mode.NORMAL])


func test_saving_keeps_the_music_setting() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", false)
	cfg.save(PATH)
	GameSettings.carrot_seconds = 9
	GameSettings.save()
	cfg = ConfigFile.new()
	cfg.load(PATH)
	assert_eq(cfg.get_value("audio", "music", true), false)

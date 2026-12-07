extends GutTest
## The Music autoload: loops the theme and remembers on/off.

var music: Node


func before_each() -> void:
	music = get_node("/root/Music")


func after_each() -> void:
	if not music.enabled:
		music.toggle()  # leave it on, as players expect


func test_theme_is_loaded_and_loops() -> void:
	var stream := music._player.stream as AudioStreamOggVorbis
	assert_not_null(stream, "theme loads")
	assert_true(stream.loop)
	assert_gt(stream.get_length(), 20.0)


func test_toggle_stops_and_restarts_and_is_remembered() -> void:
	if not music.enabled:
		music.toggle()
	assert_true(music.is_playing())
	music.toggle()
	assert_false(music.enabled)
	assert_false(music.is_playing())
	var cfg := ConfigFile.new()
	assert_ne(GameSettings.path, "user://settings.cfg", "tests must not use the real settings file")
	assert_eq(cfg.load(GameSettings.path), OK)
	assert_false(cfg.get_value("audio", "music"))
	music.toggle()
	assert_true(music.is_playing())


func test_funeral_march_pauses_the_theme_then_resumes_it() -> void:
	if not music.enabled:
		music.toggle()
	var march := music._march.stream as AudioStream
	assert_not_null(march, "march loads")
	assert_between(march.get_length(), 4.0, 9.0, "a couple of bars, not a whole song")
	music.play_funeral_march()
	assert_true(music.is_march_playing())
	assert_false(music.is_playing(), "theme paused")
	music._march.stop()
	music._on_march_finished()
	assert_true(music.is_playing(), "theme picks up again")


func test_no_funeral_march_with_music_off() -> void:
	if music.enabled:
		music.toggle()
	music.play_funeral_march()
	assert_false(music.is_march_playing())

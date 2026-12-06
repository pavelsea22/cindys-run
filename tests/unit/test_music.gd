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
	assert_eq(cfg.load(music.SETTINGS_PATH), OK)
	assert_false(cfg.get_value("audio", "music"))
	music.toggle()
	assert_true(music.is_playing())

extends GutTest
## The in-game menu in Level 1: opening pauses, settings apply and are saved.

var level: Level
var menu: GameMenu


func before_each() -> void:
	DirAccess.remove_absolute("user://test_settings.cfg")
	GameSettings.reset("user://test_settings.cfg")
	TouchControls.forced_visible = true
	level = load("res://game/levels/level_01.tscn").instantiate()
	level.show_start_screen = false
	add_child_autofree(level)
	await wait_physics_frames(3)
	menu = level._menu


func after_each() -> void:
	get_tree().paused = false
	TouchControls.forced_visible = false
	GameSettings.reset("user://test_settings.cfg")


func test_touch_menu_button_opens_and_pauses() -> void:
	assert_false(menu.is_open())
	level._touch.menu_requested.emit()
	assert_true(menu.is_open())
	assert_true(get_tree().paused)
	menu._back.pressed.emit()
	assert_false(menu.is_open())
	assert_false(get_tree().paused)


func test_corner_button_only_without_touch_controls() -> void:
	assert_false(menu._corner.visible, "touch users have Menu in the touch bar")
	level._touch.set_shown(false)
	assert_true(menu._corner.visible)


func test_carrot_plus_lengthens_the_next_carrot_power() -> void:
	menu.open()
	for i in 20:
		menu._carrot_plus.pressed.emit()
	assert_eq(GameSettings.carrot_seconds, GameSettings.CARROT_MAX)
	assert_eq(menu._carrot_value.text, "15 s")
	assert_true(menu._carrot_plus.disabled, "+ stops at 15")
	var p: PlayerController = level.players[0]
	p.give_carrot_power(load(Carrot.TUNING_PATH))
	assert_eq(p.power_time_left, 15.0)
	var cfg := ConfigFile.new()
	cfg.load("user://test_settings.cfg")
	assert_eq(int(cfg.get_value("game", "carrot_seconds")), 15, "saved for next time")


func test_carrot_minus_stops_at_3() -> void:
	for i in 10:
		menu._carrot_minus.pressed.emit()
	assert_eq(menu._carrot_value.text, "3 s")
	assert_true(menu._carrot_minus.disabled)


func test_menu_changes_easy_mode() -> void:
	menu._easy_buttons[0].pressed.emit()
	menu._easy_buttons[0].pressed.emit()
	assert_true(level.players[0].assists.walks())
	assert_eq(menu._easy_buttons[0].text, "Walk")
	assert_eq(level._touch._easy_buttons[0].text, "Walk", "touch bar agrees")


func test_jump_trail_is_off_until_switched_on() -> void:
	var p: PlayerController = level.players[0]
	assert_false(p.show_trail)
	assert_eq(menu._trails_button.text, "Off")
	menu._trails_button.pressed.emit()
	assert_true(p.show_trail)
	assert_eq(menu._trails_button.text, "On")
	var cfg := ConfigFile.new()
	cfg.load("user://test_settings.cfg")
	assert_true(bool(cfg.get_value("game", "trails")), "saved for next time")

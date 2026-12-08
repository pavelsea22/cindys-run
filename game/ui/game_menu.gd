class_name GameMenu
extends CanvasLayer
## The in-game menu: settings a player can change without a keyboard. Opens from the touch
## bar's Menu button, the small Menu button in the corner (shown when the touch controls
## aren't), or Esc; the game pauses while it is open.
##
## Rows: carrot power length (− / +, GameSettings.CARROT_MIN..MAX seconds), each player's
## Normal / Easy / Walk, music on/off, story on/off (Piggy), jump trail on/off, and a last row with Back to game
## and Dragon / Snowman / Gorilla (shortcuts straight to a fight). Level owns the actions; the menu
## shows their state (refresh) and asks for changes through signals.

signal easy_requested(player: int)
signal music_toggled
signal carrot_changed(seconds: int)
signal story_toggled
signal trails_toggled
signal boss_requested(scene_path: String)

const BACKDROP := Color(0, 0, 0, 0.45)

## Shows the corner Menu button (for mouse users; touch users have one in the touch bar).
var show_corner_button := true:
	set(value):
		show_corner_button = value
		if _corner:
			_corner.visible = value and not is_open()

var _root: Control
var _corner: Button
var _backdrop: ColorRect
var _panel: PanelContainer
var _title: Label
var _carrot_value: Label
var _carrot_minus: Button
var _carrot_plus: Button
var _row_labels: Array[Label] = []
var _easy_buttons: Array[Button] = []
var _music_button: Button
var _story_button: Button
var _trails_button: Button
var _back: Button
var _bosses: Array[Button] = []
var _carrot_default := 6.0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_corner = Button.new()
	_corner.text = "Menu"
	_corner.focus_mode = Control.FOCUS_NONE
	_corner.pressed.connect(open)
	_root.add_child(_corner)

	_backdrop = ColorRect.new()
	_backdrop.color = BACKDROP
	_root.add_child(_backdrop)

	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.16, 0.92)
	style.set_corner_radius_all(18)
	_panel.add_theme_stylebox_override("panel", style)
	_root.add_child(_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(box)

	_title = _label("Menu")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)

	var carrot := _row(box, "Carrot power")
	_carrot_minus = _button(carrot, "−", func() -> void: _step_carrot(-1))
	_carrot_value = _label("")
	_carrot_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	carrot.add_child(_carrot_value)
	_carrot_plus = _button(carrot, "+", func() -> void: _step_carrot(1))

	for i in 2:
		var row := _row(box, "Cindy" if i == 0 else "Baby Bear")
		_easy_buttons.append(_button(row, "", func() -> void: easy_requested.emit(i)))

	var music := _row(box, "Music")
	_music_button = _button(music, "", func() -> void: music_toggled.emit())
	var story := _row(box, "Story")
	_story_button = _button(story, "", func() -> void: story_toggled.emit())
	var trails := _row(box, "Jump trail")
	_trails_button = _button(trails, "", func() -> void: trails_toggled.emit())

	var last := HBoxContainer.new()
	box.add_child(last)
	_back = _button(last, "Back", close)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for boss: Array in [["Dragon", Level.DRAGON_LEVEL], ["Snowman", Level.SNOWMAN_LEVEL], ["Gorilla", Level.GORILLA_LEVEL]]:
		_bosses.append(_button(last, boss[0], func() -> void:
			close()
			boss_requested.emit(boss[1])))

	_set_open(false)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false  # never leave the next scene paused


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_set_open(true)


func close() -> void:
	_set_open(false)


func _set_open(value: bool) -> void:
	_panel.visible = value
	_backdrop.visible = value
	_corner.visible = show_corner_button and not value
	# Pauses everything but autoloads and nodes set to always run (this menu, the music).
	if is_inside_tree():
		get_tree().paused = value


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
		_set_open(not is_open())
		get_viewport().set_input_as_handled()


## Shows the current settings. carrot_default: the tuning file's duration, used until the
## player picks one.
func refresh(easy_modes: Array[int], music_on: bool, carrot_default: float) -> void:
	_carrot_default = carrot_default
	var seconds := roundi(GameSettings.carrot_duration(carrot_default))
	_carrot_value.text = "%d s" % seconds
	_carrot_minus.disabled = seconds <= GameSettings.CARROT_MIN
	_carrot_plus.disabled = seconds >= GameSettings.CARROT_MAX
	for i in 2:
		_easy_buttons[i].text = Assists.MODE_NAMES[easy_modes[i]]
	_music_button.text = "On" if music_on else "Off"
	_story_button.text = "On" if GameSettings.story else "Off"
	_trails_button.text = "On" if GameSettings.trails else "Off"


func _step_carrot(delta: int) -> void:
	var seconds := GameSettings.step_carrot(GameSettings.carrot_duration(_carrot_default), delta)
	carrot_changed.emit(seconds)


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	var unit := minf(size.y, size.x * 0.6)
	var font := int(unit * 0.05)
	var title_font := int(unit * 0.065)
	_root.size = size
	_backdrop.size = size
	_corner.add_theme_font_size_override("font_size", int(unit * 0.04))
	_corner.reset_size()
	_corner.position = Vector2(size.x - _corner.size.x - unit * 0.03, unit * 0.03)
	_title.add_theme_font_size_override("font_size", title_font)
	var big := Vector2(unit * 0.13, unit * 0.095)  # buttons big enough for small fingers
	for c in _panel.find_children("*", "Control", true, false):
		if c is Button:
			(c as Button).add_theme_font_size_override("font_size", font)
			c.custom_minimum_size = big
		elif c is Label and c != _title:
			(c as Label).add_theme_font_size_override("font_size", font)
		elif c is HBoxContainer:
			c.add_theme_constant_override("separation", int(unit * 0.03))
	for l in _row_labels:
		l.custom_minimum_size.x = unit * 0.42
	_carrot_value.custom_minimum_size.x = unit * 0.14
	# One-button rows as wide as the carrot row's − value +, so the column lines up.
	var wide := big.x * 2.0 + unit * 0.14 + unit * 0.06
	for b in _easy_buttons + [_music_button, _story_button, _trails_button]:
		b.custom_minimum_size.x = wide
	_back.custom_minimum_size = Vector2(0, big.y)
	for b in _bosses:
		b.custom_minimum_size = Vector2(big.x * 2.0, big.y)
	var style := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_left = unit * 0.06
	style.content_margin_right = unit * 0.06
	style.content_margin_top = unit * 0.025
	style.content_margin_bottom = unit * 0.035
	(_panel.get_child(0) as VBoxContainer).add_theme_constant_override("separation", int(unit * 0.018))
	_panel.reset_size()
	_panel.position = ((size - _panel.get_combined_minimum_size()) / 2.0).round()


func _row(box: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	box.add_child(row)
	var name := _label(text)
	_row_labels.append(name)
	row.add_child(name)
	return row


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _button(row: HBoxContainer, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	row.add_child(b)
	return b

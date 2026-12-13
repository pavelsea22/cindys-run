class_name TouchControls
extends CanvasLayer
## On-screen controls for phones and tablets: movement and jump buttons (see TouchState),
## a small top bar (Menu, each player's Easy setting, Restart, Next level, 1P/2P, Full screen,
## Music on/off), and a "turn sideways" hint in
## portrait. Shown on devices whose main pointer is a finger, or after the first real touch;
## press M on a computer to show them and test with the mouse.
##
## Lives in the game's canvas (it scales with the window like the world does), so buttons
## stay a comfortable size relative to the screen on any device.

signal restart_requested
signal next_level_requested
signal two_player_changed(enabled: bool)
signal music_toggled
signal menu_requested
## The Easy button for a player was tapped (Level steps their mode and calls show_easy_modes).
signal easy_requested(player: int)

const IDLE := Color(1, 1, 1, 0.22)
const HELD := Color(1, 1, 1, 0.5)
const OUTLINE := Color(1, 1, 1, 0.55)
## The "turn sideways" hint shows this long after turning to portrait, then fades.
const PORTRAIT_HINT_SECONDS := 3.0
const PORTRAIT_HINT_FADE := 0.6

## Kept across scene changes, so 2P mode and visibility survive "next level" and restarts.
static var two_player := false
static var forced_visible := false

const HONEY_SPRITE_PATH := "res://assets/objects/honey_pot.png"
const CARROT_SPRITE_PATH := "res://assets/objects/thrown_carrot.png"

var state := TouchState.new()
var shown := false

var _pad: Control
var _honey_sprite: Texture2D
var _carrot_sprite: Texture2D
var _bar: HBoxContainer
var _two_p_button: Button
var _music_button: Button
var _easy_buttons: Array[Button] = []
var _easy_modes: Array[int] = [0, 0]
var _portrait_hint: MessageCard
var _was_portrait := false
var _hint_tween: Tween


func _ready() -> void:
	_honey_sprite = load(HONEY_SPRITE_PATH) as Texture2D
	_carrot_sprite = load(CARROT_SPRITE_PATH) as Texture2D
	layer = 20
	_pad = Control.new()
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	add_child(_pad)

	_bar = HBoxContainer.new()
	add_child(_bar)
	_add_bar_button("Menu", func() -> void: menu_requested.emit())
	for i in 2:
		_easy_buttons.append(_add_bar_button("", func() -> void: easy_requested.emit(i)))
	_add_bar_button("Restart", func() -> void: restart_requested.emit())
	_add_bar_button("Next", func() -> void: next_level_requested.emit())
	_two_p_button = _add_bar_button("2P", _toggle_two_player)
	_add_bar_button("Full", _toggle_fullscreen)
	_music_button = _add_bar_button("Music", func() -> void: music_toggled.emit())

	_portrait_hint = MessageCard.new()
	add_child(_portrait_hint)
	_portrait_hint.show_message("Turn your device sideways", "The game plays best in landscape")
	_portrait_hint.visible = false

	get_viewport().size_changed.connect(_relayout)
	set_shown(forced_visible or device_has_touch())


## Whether this device is mainly used by touch.
## Not DisplayServer.is_touchscreen_available(): with "emulate touch from mouse" on (needed for
## testing with M), it says yes on every computer.
static func device_has_touch() -> bool:
	var web := OS.has_feature("web")
	var coarse := false
	if web:
		coarse = bool(JavaScriptBridge.eval("window.matchMedia('(pointer: coarse)').matches", true))
	return should_show_by_default(web, coarse, OS.has_feature("mobile"), Input.get_connected_joypads().size())


## Pure rule, unit-tested: in a browser, trust the pointer type (a finger is "coarse");
## elsewhere, only phones and tablets (mobile OS) without a gamepad. Handhelds like the
## Anbernic report their built-in buttons as a gamepad, so they get no on-screen buttons.
static func should_show_by_default(web: bool, coarse_pointer: bool, mobile_os: bool, joypads: int) -> bool:
	if web:
		return coarse_pointer
	return mobile_os and joypads == 0


func set_shown(value: bool) -> void:
	shown = value
	visible = value
	state.release_all()
	_relayout()


## M key on a computer: show or hide the touch controls for testing.
func toggle_forced() -> void:
	forced_visible = not shown
	set_shown(forced_visible)


func _relayout() -> void:
	_apply_layout(get_viewport().get_visible_rect().size)


func _apply_layout(size: Vector2) -> void:
	state.layout(size, two_player)
	var r := minf(size.y * 0.11, size.x * 0.07)
	var font := int(r * 0.42)
	for b in _bar.get_children():
		(b as Button).add_theme_font_size_override("font_size", font)
		(b as Button).custom_minimum_size = Vector2(r * 0.9, r * 0.85)
	_two_p_button.text = "1P" if two_player else "2P"
	_update_easy_buttons()
	update_music_button()
	# Measure after updating both player labels and the second button's visibility.
	_bar.reset_size()
	var inset: float = r * 0.3
	var fit: float = minf(1.0, (size.x - 2.0 * inset) / maxf(1.0, _bar.size.x))
	_bar.scale = Vector2.ONE * fit
	_bar.position = Vector2(size.x - _bar.size.x * fit - inset, inset)
	_portrait_hint.layout_in(size)
	var portrait := size.y > size.x
	if portrait and not _was_portrait:
		_flash_portrait_hint()
	elif not portrait:
		_hide_portrait_hint()
	_was_portrait = portrait
	_pad.size = size
	_pad.queue_redraw()


func _input(event: InputEvent) -> void:
	if not shown:
		# A real finger (not a mouse click turned into a touch) brings the controls up.
		var first := event as InputEventScreenTouch
		if first and first.device != InputEvent.DEVICE_ID_EMULATION:
			set_shown(true)
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			state.touch_down(touch.index, touch.position)
		else:
			state.touch_up(touch.index)
		_pad.queue_redraw()
		return
	var drag := event as InputEventScreenDrag
	if drag:
		state.touch_move(drag.index, drag.position)
		_pad.queue_redraw()


func _draw_pad() -> void:
	for b in state.buttons:
		var held := state.is_button_held(b)
		_pad.draw_circle(b.center, b.radius, HELD if held else IDLE)
		_pad.draw_arc(b.center, b.radius, 0.0, TAU, 48, OUTLINE, 3.0)
		var s := b.radius * 0.42
		var c := b.center
		var arrow: PackedVector2Array
		match b.kind:
			TouchState.Kind.LEFT:
				arrow = [c + Vector2(-s, 0), c + Vector2(s * 0.7, -s), c + Vector2(s * 0.7, s)]
			TouchState.Kind.RIGHT:
				arrow = [c + Vector2(s, 0), c + Vector2(-s * 0.7, -s), c + Vector2(-s * 0.7, s)]
			TouchState.Kind.JUMP:
				arrow = [c + Vector2(0, -s), c + Vector2(-s, s * 0.7), c + Vector2(s, s * 0.7)]
			TouchState.Kind.THROW when b.player == 1:
				# Baby Bear's: honey pot sprite, sized to roughly match the original icon.
				if _honey_sprite != null:
					var pot := s * 2.0
					_pad.draw_texture_rect(_honey_sprite,
							Rect2(c - Vector2(pot, pot) / 2.0, Vector2(pot, pot)), false)
				else:
					ThrownCarrot.draw_honey(_pad, c, s / 9.0)
			TouchState.Kind.THROW:
				# Cindy's carrot: thrown_carrot sprite (24×12 game units, horizontal).
				if _carrot_sprite != null:
					var cw := s * 2.0
					var ch := s * 1.0
					_pad.draw_texture_rect(_carrot_sprite,
							Rect2(c - Vector2(cw, ch) / 2.0, Vector2(cw, ch)), false)
				else:
					_pad.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s), c + Vector2(-s * 0.1, -s * 0.7), c + Vector2(s * 0.7, s * 0.1)]), Color(1.0, 0.55, 0.1))
					for tip in [Vector2(0.5, -1.2), Vector2(1.0, -1.0), Vector2(1.2, -0.5)]:
						_pad.draw_line(c + Vector2(s * 0.3, -s * 0.3), c + tip * s, Color(0.25, 0.65, 0.25), 4.0)
		if not arrow.is_empty():
			_pad.draw_colored_polygon(arrow, Color(1, 1, 1, 0.85))
		if two_player:
			# Small player label above each cluster's jump button.
			if b.kind == TouchState.Kind.JUMP:
				var label := "Cindy" if b.player == 0 else "Baby Bear"
				var font := ThemeDB.fallback_font
				var size := int(b.radius * 0.35)
				var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
				_pad.draw_string(font, c + Vector2(-w / 2.0, -b.radius - size * 0.5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.8))


## The throw button comes and goes with boss fights and with enemies in range.
func show_throw(on: bool) -> void:
	if state.throw_shown != on:
		state.set_throw(on)
		_pad.queue_redraw()


## Shows the hint, then fades it out; playing in portrait is allowed, just not ideal.
func _flash_portrait_hint() -> void:
	_hide_portrait_hint()
	_portrait_hint.modulate.a = 1.0
	_portrait_hint.visible = true
	_hint_tween = create_tween()
	_hint_tween.tween_interval(PORTRAIT_HINT_SECONDS)
	_hint_tween.tween_property(_portrait_hint, "modulate:a", 0.0, PORTRAIT_HINT_FADE)
	_hint_tween.tween_callback(func() -> void: _portrait_hint.visible = false)


func hide_portrait_hint() -> void:
	_hide_portrait_hint()


func _hide_portrait_hint() -> void:
	if _hint_tween:
		_hint_tween.kill()
		_hint_tween = null
	_portrait_hint.visible = false


## Shows each player's easy setting on their button (Assists.Mode values).
func show_easy_modes(modes: Array[int]) -> void:
	_easy_modes = modes.duplicate()
	if is_inside_tree():
		_relayout()  # labels change width; keep the bar in the corner


func _update_easy_buttons() -> void:
	for i in _easy_buttons.size():
		var b := _easy_buttons[i]
		b.visible = i == 0 or two_player
		b.text = easy_button_text(i, _easy_modes[i], two_player)
		b.modulate.a = 0.6 if _easy_modes[i] == Assists.Mode.NORMAL else 1.0


## "Easy", "Walk" or "Normal"; with two players, prefixed by whose it is. Pure, unit-tested.
static func easy_button_text(player: int, mode: int, p_two_player: bool) -> String:
	var name: String = Assists.MODE_NAMES[mode]
	if not p_two_player:
		return name
	return ("Cindy: " if player == 0 else "Bear: ") + name


## Dims the Music button while music is off.
func update_music_button() -> void:
	var on := true
	var music := get_node_or_null("/root/Music")
	if music:
		on = music.enabled
	_music_button.modulate.a = 1.0 if on else 0.45


func _add_bar_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	_bar.add_child(b)
	return b


func _toggle_two_player() -> void:
	two_player = not two_player
	_relayout()
	two_player_changed.emit(two_player)


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

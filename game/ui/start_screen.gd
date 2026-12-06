class_name StartScreen
extends CanvasLayer
## "Tap to play" screen for the browser build: the title art with a pulsing prompt. The
## level waits underneath until the first tap, click or key press. That full tap is also what lets browsers (iPhone Safari
## especially, which only unlocks audio when a finger lifts) start the music right away.

signal dismissed

## The title art's sky, filling the screen around it when the window isn't 16:9.
const SKY := Color(0.1569, 0.5765, 0.9882)
const ART := preload("res://assets/title_art.png")

var _art: TextureRect
var _pill: PanelContainer
var _prompt: Label
var _time := 0.0
var _waiting := true


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sky := ColorRect.new()
	sky.color = SKY
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	_art = TextureRect.new()
	_art.texture = ART
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_pill = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.16, 0.72)
	style.set_corner_radius_all(999)
	_pill.add_theme_stylebox_override("panel", style)
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pill)
	_prompt = Label.new()
	_prompt.text = "Tap to play" if TouchControls.device_has_touch() else "Click or press any key to play"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(_prompt)
	get_viewport().size_changed.connect(_layout)
	_layout()


## The art fits the screen without cropping. The prompt sits low over the art's grass, or
## in the spare sky below the art on a tall portrait screen.
func _layout() -> void:
	var area := get_viewport().get_visible_rect().size
	_art.position = Vector2.ZERO
	_art.size = area
	var art_h := minf(area.y, area.x * ART.get_height() / ART.get_width())
	var art_bottom := (area.y + art_h) / 2.0
	var portrait := area.y > area.x
	var font := int(clampf(area.x * (0.055 if portrait else 0.026), 18.0, 64.0))
	_prompt.add_theme_font_size_override("font_size", font)
	var style := _pill.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_left = font
	style.content_margin_right = font
	style.content_margin_top = font * 0.3
	style.content_margin_bottom = font * 0.35
	_pill.size = Vector2.ZERO
	_pill.size = _pill.get_combined_minimum_size()
	var y := art_bottom - _pill.size.y - area.y * 0.025
	if portrait:
		y = art_bottom + (area.y - art_bottom - _pill.size.y) * 0.4
	_pill.position = Vector2((area.x - _pill.size.x) / 2.0, y).round()


func _process(delta: float) -> void:
	_time += delta
	_prompt.modulate.a = 0.8 + 0.2 * cos(_time * 3.0)


func _input(event: InputEvent) -> void:
	if not _waiting:
		return
	var released_touch := event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed
	var released_click := event is InputEventMouseButton and not (event as InputEventMouseButton).pressed
	var key := event is InputEventKey and (event as InputEventKey).pressed
	var pad := event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed
	if released_touch or released_click or key or pad:
		_waiting = false
		get_viewport().set_input_as_handled()
		dismissed.emit()
		queue_free()

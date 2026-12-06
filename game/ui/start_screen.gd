class_name StartScreen
extends CanvasLayer
## "Tap to play" screen for the browser build: the title art with a pulsing prompt. The
## scenery, characters and banner are separate layers, so it fills any window shape. The
## level waits underneath until the first tap, click or key press. That full tap is also
## what lets browsers (iPhone Safari especially, which only unlocks audio when a finger
## lifts) start the music right away.

signal dismissed

const BACKGROUND := preload("res://assets/title/background.png")
const HEROES := preload("res://assets/title/heroes.png")
const BANNER := preload("res://assets/title/banner.png")
## The background's top row, continued above it when the screen is taller than the art.
const SKY := Color(0.1294, 0.5961, 0.9922)
# Layout, as fractions. tools/make_title_art.py uses the same numbers for the boot splash.
const GRASS_TOP := 662.0 / 823.0  ## where the characters stand, down the background
const DIRT_MIDDLE := 775.0 / 823.0  ## where the prompt goes
const LANDSCAPE_BG_HEIGHT := 0.8  ## the background covers at least this much of a wide screen
const PORTRAIT_BG_HEIGHT := 0.62
const HEROES_HEIGHT := 0.42  ## of the screen height (wide) ...
const PORTRAIT_HEROES_WIDTH := 0.85  ## ... or of the screen width (tall)
const BANNER_WIDTH := 0.62
const PORTRAIT_BANNER_WIDTH := 0.92
const TOP_MARGIN := 0.05
const BANNER_GAP := 0.06

var _background: TextureRect
var _heroes: TextureRect
var _banner: TextureRect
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
	_background = _picture(BACKGROUND)
	_heroes = _picture(HEROES)
	_banner = _picture(BANNER)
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


func _picture(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


## The scenery fills the screen's width and sits on its bottom edge (the sky continues
## above it on tall screens). The characters stand on its grass, the banner is centered
## in the sky above them, and the prompt sits on the dirt.
func _layout() -> void:
	var area := get_viewport().get_visible_rect().size
	var portrait := area.y > area.x
	var bg_size := Vector2(BACKGROUND.get_size())
	var s := maxf(area.x / bg_size.x, area.y * (PORTRAIT_BG_HEIGHT if portrait else LANDSCAPE_BG_HEIGHT) / bg_size.y)
	var bg := bg_size * s
	var bg_top := area.y - bg.y
	_background.position = Vector2((area.x - bg.x) / 2.0, bg_top)
	_background.size = bg

	var heroes_aspect := float(HEROES.get_width()) / HEROES.get_height()
	var hh := area.x * PORTRAIT_HEROES_WIDTH / heroes_aspect if portrait else area.y * HEROES_HEIGHT
	var heroes := Vector2(hh * heroes_aspect, hh)
	var heroes_top := bg_top + bg.y * GRASS_TOP - hh * 0.96
	_heroes.position = Vector2((area.x - heroes.x) / 2.0, heroes_top)
	_heroes.size = heroes

	var banner_aspect := float(BANNER.get_width()) / BANNER.get_height()
	var top := area.y * TOP_MARGIN
	var bw := minf(area.x * (PORTRAIT_BANNER_WIDTH if portrait else BANNER_WIDTH), (heroes_top - top) * banner_aspect)
	var banner := Vector2(bw, bw / banner_aspect)
	# Centered in the sky above the characters, but no further from them than BANNER_GAP.
	var gap := minf((heroes_top - top - banner.y) / 2.0, area.y * BANNER_GAP)
	_banner.position = Vector2((area.x - banner.x) / 2.0, heroes_top - banner.y - gap)
	_banner.size = banner

	var font := int(clampf(area.x * (0.055 if portrait else 0.026), 16.0, 64.0))
	_prompt.add_theme_font_size_override("font_size", font)
	var style := _pill.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_left = font
	style.content_margin_right = font
	style.content_margin_top = font * 0.3
	style.content_margin_bottom = font * 0.35
	_pill.size = Vector2.ZERO
	_pill.size = _pill.get_combined_minimum_size()
	var y := minf(bg_top + bg.y * DIRT_MIDDLE - _pill.size.y / 2.0, area.y - _pill.size.y - 4.0)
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

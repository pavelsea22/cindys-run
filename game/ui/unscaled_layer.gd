class_name UnscaledLayer
extends CanvasLayer
## A CanvasLayer that cancels the window's stretch scaling, so debug UI stays a steady,
## readable size while the game world scales with the window.
## Players adjust the size with - / = (handled by the room); the choice persists in user://.
## Lay out children with layer_size(), and re-layout on `relayout`.

signal relayout

const GROUP := "unscaled_layers"
const SETTINGS_PATH := "user://debug_ui.cfg"
const MIN_SIZE := 0.3
const MAX_SIZE := 5.0

## Debug UI size in device pixels per UI unit. Shared by every UnscaledLayer.
static var ui_size: float = -1.0


func _ready() -> void:
	add_to_group(GROUP)
	if ui_size <= 0.0:
		ui_size = _load_size()
	get_viewport().size_changed.connect(_update_scale)
	_update_scale.call_deferred()


## Size of the visible area in this layer's own units.
func layer_size() -> Vector2:
	return get_viewport().get_visible_rect().size / scale.x


## Grows (factor > 1) or shrinks every debug UI layer, and remembers the choice.
static func adjust(tree: SceneTree, factor: float) -> void:
	ui_size = clampf(ui_size * factor, MIN_SIZE, MAX_SIZE)
	var cfg := ConfigFile.new()
	cfg.set_value("debug_ui", "size", ui_size)
	cfg.save(SETTINGS_PATH)
	for node in tree.get_nodes_in_group(GROUP):
		(node as UnscaledLayer)._update_scale()


static func _load_size() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var saved := float(cfg.get_value("debug_ui", "size", 0.0))
		if saved > 0.0:
			return clampf(saved, MIN_SIZE, MAX_SIZE)
	return _default_size()


static func _default_size() -> float:
	var screen_scale := DisplayServer.screen_get_scale()
	# Some setups report 1 on a Retina display; a very wide pixel count is a good hint it's HiDPI.
	if screen_scale <= 1.0 and DisplayServer.screen_get_size().x >= 2200:
		screen_scale = 2.0
	return 0.85 * screen_scale


func _update_scale() -> void:
	var stretch := get_viewport().get_final_transform().get_scale().x
	if stretch <= 0.0:
		stretch = 1.0
	scale = Vector2.ONE * (ui_size / stretch)
	relayout.emit()

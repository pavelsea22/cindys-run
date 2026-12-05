class_name UnscaledLayer
extends CanvasLayer
## A CanvasLayer that cancels the window's stretch scaling, so debug UI stays at a normal
## on-screen size (UI_SIZE x the OS's normal text size) while the game world scales with the window.
## Lay out children with layer_size(), and re-layout on `relayout`.

signal relayout

## Size of debug UI relative to Godot's default (16 px text). 0.8 gives roughly 12-13 pt text.
const UI_SIZE := 0.8


func _ready() -> void:
	get_viewport().size_changed.connect(_update_scale)
	_update_scale.call_deferred()


## Size of the visible area in this layer's own units (screen points).
func layer_size() -> Vector2:
	return get_viewport().get_visible_rect().size / scale.x


func _update_scale() -> void:
	var stretch := get_viewport().get_final_transform().get_scale().x
	if stretch <= 0.0:
		stretch = 1.0
	var screen_scale := DisplayServer.screen_get_scale()
	scale = Vector2.ONE * (UI_SIZE * screen_scale / stretch)
	relayout.emit()

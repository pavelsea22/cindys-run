class_name UnscaledLayer
extends CanvasLayer
## A CanvasLayer that cancels the window's stretch scaling, so debug UI stays at a normal
## on-screen size (in OS points) while the game world scales with the window.
## Lay out children with layer_size(), and re-layout on `relayout`.

signal relayout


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
	scale = Vector2.ONE * (screen_scale / stretch)
	relayout.emit()

class_name MessageCard
extends PanelContainer
## A centered, rounded card with a big title and a smaller line or two below it
## ("Level complete!" / time / how to play again). Sizes itself to the screen, keeps a
## margin from every edge and wraps long lines, so it looks right in portrait too.

## Fraction of the screen width the card may use, and its widest size in UI units.
const MAX_WIDTH_FRACTION := 0.84
const MAX_WIDTH := 560.0

var _title: Label
var _detail: Label


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.16, 0.72)
	style.set_corner_radius_all(18)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 16
	style.content_margin_bottom = 18
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_title = _make_label()
	_detail = _make_label()
	_detail.modulate = Color(1, 1, 1, 0.9)
	box.add_child(_title)
	box.add_child(_detail)
	visible = false


func show_message(title: String, detail: String) -> void:
	_title.text = title
	_detail.text = detail
	visible = true


## Centers the card in an area of the given size (the layer's own units).
func layout_in(area: Vector2) -> void:
	var width := minf(area.x * MAX_WIDTH_FRACTION, MAX_WIDTH)
	var title_size := int(clampf(width * 0.11, 20.0, 48.0))
	_title.add_theme_font_size_override("font_size", title_size)
	_detail.add_theme_font_size_override("font_size", int(title_size * 0.55))
	var inner := width - 48.0
	_title.custom_minimum_size.x = inner
	_detail.custom_minimum_size.x = inner
	size = Vector2(width, 0)
	_fit(area)
	# Wrapped text only knows its height once its width is applied: fit again next frame.
	_fit.call_deferred(area)


func _fit(area: Vector2) -> void:
	size = Vector2(size.x, get_combined_minimum_size().y)
	position = ((area - size) / 2.0).round()
	position.y = maxf(position.y - area.y * 0.08, 8.0)  # a little above center, over the action


func _make_label() -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

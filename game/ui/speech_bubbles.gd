class_name SpeechBubbles
extends CanvasLayer
## Comic-style speech bubbles for a conversation: one bubble at a time, pointing at whoever
## is talking. Piggy's line shows her words; the player's bubble lists answers with one
## highlighted. Drawn on screen (not in the world), so text stays readable at any camera
## zoom, and kept inside the screen. Tapping an answer picks it; tapping Piggy's bubble goes on.

signal option_tapped(index: int)
signal line_tapped

const BUBBLE := Color(1, 1, 1, 0.97)
const INK := Color(0.12, 0.12, 0.18)
const HIGHLIGHT := Color(1.0, 0.9, 0.45)

var _panel: PanelContainer
var _box: VBoxContainer
var _name: Label
var _tail: Control
var _anchor: Node2D
var _anchor_offset := Vector2.ZERO
var _option_buttons: Array[Button] = []
var _font := 20
var _highlight := 0
## Arrows are drawn, not typed: the web build's font has no ▶ / ▼ characters.
var _more: TextureRect
## What is showing, for tests: the line, or the answers ("" / empty when hidden).
var shown_text := ""
var shown_options := PackedStringArray()


func _ready() -> void:
	layer = 15  # under the touch controls (20) and the menu (30)
	_tail = Control.new()
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail.draw.connect(_draw_tail)
	add_child(_tail)

	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BUBBLE
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.gui_input.connect(_on_panel_input)
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.add_child(_box)
	_name = Label.new()
	_box.add_child(_name)
	hide_all()


## Piggy (or anyone) says a line. anchor: the node to point at; offset: from its origin.
func show_line(speaker: String, text: String, anchor: Node2D, offset: Vector2, color: Color) -> void:
	_clear()
	_set_speaker(speaker, color, anchor, offset)
	var l := _label(text)
	_box.add_child(l)
	_more = TextureRect.new()
	_more.size_flags_horizontal = Control.SIZE_SHRINK_END
	_more.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_more.modulate = Color(1, 1, 1, 0.5)
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_more)
	shown_text = text
	_show()


## The player's answers, with one highlighted.
func show_choices(speaker: String, options: PackedStringArray, highlight: int, anchor: Node2D, offset: Vector2, color: Color) -> void:
	if _panel.visible and shown_options == options and _anchor == anchor:
		_set_highlight(highlight)  # same answers: just move the highlight
		return
	_clear()
	_set_speaker(speaker, color, anchor, offset)
	for i in options.size():
		var b := Button.new()
		b.text = options[i]
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: option_tapped.emit(i))
		_box.add_child(b)
		_option_buttons.append(b)
	shown_options = options
	_set_highlight(highlight)
	_show()


func hide_all() -> void:
	_panel.visible = false
	_tail.visible = false
	_anchor = null
	shown_text = ""
	shown_options = PackedStringArray()


func is_showing() -> bool:
	return _panel.visible


func _process(_dt: float) -> void:
	if _panel.visible:
		_place()


func _set_speaker(speaker: String, color: Color, anchor: Node2D, offset: Vector2) -> void:
	_name.text = speaker
	_name.add_theme_color_override("font_color", color)
	_anchor = anchor
	_anchor_offset = offset


func _set_highlight(index: int) -> void:
	_highlight = index
	var size := maxi(8, int(_choice_font() * 0.75))
	var arrow := _triangle(size, false)
	var blank := _triangle(size, false, true)
	for i in _option_buttons.size():
		var b := _option_buttons[i]
		var on := i == index
		var style := StyleBoxFlat.new()
		style.bg_color = HIGHLIGHT if on else Color(0, 0, 0, 0)
		style.set_corner_radius_all(10)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, style)
		b.icon = arrow if on else blank  # a blank of the same size keeps the text lined up
		b.add_theme_constant_override("h_separation", int(size * 0.8))
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, INK)


## Answers are smaller than Piggy's lines, so a list of answers still fits above the speaker.
func _choice_font() -> int:
	return maxi(13, int(_font * 0.72))


## A solid triangle in INK, pointing right (or down); `empty` gives a clear one of the same size.
static func _triangle(size: int, down: bool, empty := false) -> ImageTexture:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if not empty:
		for y in size:
			for x in size:
				# Right-pointing: the column x is filled within a band that narrows to the tip.
				var u := float(x) + 0.5
				var v := absf(float(y) + 0.5 - size / 2.0)
				var inside := v <= (size - u) / 2.0 if not down else false
				if down:
					var dv := float(y) + 0.5
					var du := absf(float(x) + 0.5 - size / 2.0)
					inside = du <= (size - dv) / 2.0
				if inside:
					img.set_pixel(x, y, INK)
	return ImageTexture.create_from_image(img)


func _clear() -> void:
	for c in _box.get_children():
		if c != _name:
			_box.remove_child(c)
			c.queue_free()
	_option_buttons.clear()
	shown_text = ""
	shown_options = PackedStringArray()


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", INK)
	return l


func _show() -> void:
	_panel.visible = true
	_tail.visible = true
	_layout_fonts()
	_place()
	_place.call_deferred()  # wrapped text knows its height a frame later


func _layout_fonts() -> void:
	var size := get_viewport().get_visible_rect().size
	var unit := minf(size.y, size.x * 0.6)
	_font = maxi(14, int(unit * 0.05))
	var choice_font := _choice_font()
	var max_text := minf(size.x * 0.8, unit * 1.1) - _font * 1.6
	for c in _box.get_children():
		if c is Button:
			c.add_theme_font_size_override("font_size", choice_font)
		elif c is Label and c != _name:
			var l := c as Label
			l.add_theme_font_size_override("font_size", _font)
			# As wide as the text needs, wrapping only past the widest bubble.
			var text_w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font).x
			l.custom_minimum_size.x = minf(text_w + 2.0, max_text)
	_name.add_theme_font_size_override("font_size", int(_font * 0.8))
	if _more and is_instance_valid(_more):
		_more.texture = _triangle(maxi(8, int(_font * 0.55)), true)
	if not _option_buttons.is_empty():
		_set_highlight(_highlight)  # arrows sized to the new font
	var style := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_left = _font * 0.8
	style.content_margin_right = _font * 0.8
	style.content_margin_top = _font * 0.4
	style.content_margin_bottom = _font * 0.5


## Puts the bubble above its speaker, inside the screen, with the tail pointing at them.
func _place() -> void:
	if _anchor == null or not is_instance_valid(_anchor):
		return
	var screen := get_viewport().get_visible_rect().size
	var point := get_viewport().get_canvas_transform() * (_anchor.global_position + _anchor_offset)
	_panel.reset_size()
	var s := _panel.get_combined_minimum_size()
	_panel.size = s
	var tail := _font * 1.2
	var margin := 8.0
	var pos := Vector2(point.x - s.x / 2.0, point.y - tail - s.y)
	pos.x = clampf(pos.x, margin, maxf(margin, screen.x - s.x - margin))
	pos.y = clampf(pos.y, margin, maxf(margin, screen.y - s.y - margin))
	_panel.position = pos.round()
	_tail.position = Vector2.ZERO
	_tail.size = screen
	_tail.set_meta("from", Vector2(clampf(point.x, pos.x + 20, pos.x + s.x - 20), pos.y + s.y - 3))
	_tail.set_meta("to", point)
	_tail.queue_redraw()


func _draw_tail() -> void:
	if not _tail.has_meta("from"):
		return
	var from: Vector2 = _tail.get_meta("from")
	var to: Vector2 = _tail.get_meta("to")
	if to.y <= from.y:
		return  # bubble pushed below its speaker (top of screen): no tail
	var w := _font * 0.5
	var tri := PackedVector2Array([from + Vector2(-w, 0), from + Vector2(w, 0), to])
	_tail.draw_colored_polygon(tri, BUBBLE)
	_tail.draw_line(tri[0], tri[2], INK, 3.0)
	_tail.draw_line(tri[1], tri[2], INK, 3.0)


func _on_panel_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap and tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT and _option_buttons.is_empty():
		line_tapped.emit()

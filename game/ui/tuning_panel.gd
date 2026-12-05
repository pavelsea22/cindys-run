class_name TuningPanel
extends CanvasLayer
## In-game sliders for every MovementTuning value. Changes apply instantly.
## "Save" writes the values back to the character's .tres file (works when run from the editor).

var _characters: Array[CharacterDef] = []
var _current: CharacterDef
var _panel: PanelContainer
var _rows: VBoxContainer
var _picker: OptionButton
var _status: Label
var _sliders: Dictionary = {}  # property name -> HSlider


func _ready() -> void:
	layer = 10
	_panel = PanelContainer.new()
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -330
	_panel.offset_top = 8
	_panel.offset_right = -8
	_panel.offset_bottom = -8
	add_child(_panel)

	var outer := VBoxContainer.new()
	_panel.add_child(outer)

	var title := Label.new()
	title.text = "Feel tuning  (F1 to hide)"
	outer.add_child(title)

	_picker = OptionButton.new()
	_picker.focus_mode = Control.FOCUS_NONE
	_picker.item_selected.connect(_on_character_picked)
	outer.add_child(_picker)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)

	var buttons := HBoxContainer.new()
	outer.add_child(buttons)
	for spec in [["Save", _on_save], ["Revert", _on_revert]]:
		var b := Button.new()
		b.text = spec[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(spec[1])
		buttons.add_child(b)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	outer.add_child(_status)


func set_characters(defs: Array[CharacterDef]) -> void:
	_characters = defs
	_picker.clear()
	for d in defs:
		_picker.add_item(d.display_name)
	if not defs.is_empty():
		_show(defs[0])


func toggle() -> void:
	visible = not visible


func _on_character_picked(index: int) -> void:
	_show(_characters[index])


func _show(def: CharacterDef) -> void:
	_current = def
	_sliders.clear()
	for child in _rows.get_children():
		child.queue_free()

	# Group headers are shown only if at least one slider follows (skips Resource's built-in groups).
	var pending_header := ""
	for prop in def.tuning.get_property_list():
		var usage: int = prop.usage
		if usage & PROPERTY_USAGE_GROUP:
			pending_header = String(prop.name)
			continue
		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or prop.type != TYPE_FLOAT:
			continue
		if prop.hint != PROPERTY_HINT_RANGE:
			continue
		if pending_header != "":
			var header := Label.new()
			header.text = pending_header
			header.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
			_rows.add_child(header)
			pending_header = ""
		_add_slider(String(prop.name), String(prop.hint_string))
	_status.text = def.tuning.resource_path


func _add_slider(prop_name: String, hint: String) -> void:
	var parts := hint.split(",")
	var row := HBoxContainer.new()
	_rows.add_child(row)

	var label := Label.new()
	label.text = prop_name.replace("_", " ")
	label.custom_minimum_size.x = 150
	label.clip_text = true
	row.add_child(label)

	var slider := HSlider.new()
	slider.min_value = float(parts[0])
	slider.max_value = float(parts[1])
	slider.step = float(parts[2]) if parts.size() > 2 else 0.0
	slider.value = _current.tuning.get(prop_name)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size.x = 56
	value_label.text = _fmt(slider.value)
	row.add_child(value_label)

	slider.value_changed.connect(func(v: float) -> void:
		_current.tuning.set(prop_name, v)
		value_label.text = _fmt(v)
	)
	_sliders[prop_name] = slider


func _on_save() -> void:
	var path := _current.tuning.resource_path
	var err := ResourceSaver.save(_current.tuning, path)
	_status.text = ("Saved " + path) if err == OK else ("Save failed (%s). Run from the Godot editor to save." % error_string(err))


func _on_revert() -> void:
	var path := _current.tuning.resource_path
	var fresh := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MovementTuning
	if fresh == null:
		_status.text = "Could not reload " + path
		return
	for prop_name in _sliders:
		_current.tuning.set(prop_name, fresh.get(prop_name))
	_show(_current)
	_status.text = "Reverted to " + path


static func _fmt(v: float) -> String:
	return ("%.2f" % v) if absf(v) < 10.0 else ("%.0f" % v)

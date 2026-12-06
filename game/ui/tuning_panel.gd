class_name TuningPanel
extends UnscaledLayer
## In-game sliders for every value of a tuning resource (each character's MovementTuning,
## carrot power, ...). Changes apply instantly. "Save" writes all values back to the .tres
## file (works when run from the editor).

var _names: PackedStringArray = []
var _resources: Array[Resource] = []
var _current: Resource
var _panel: PanelContainer
var _rows: VBoxContainer
var _picker: OptionButton
var _status: Label
var _sliders: Dictionary = {}  # property name -> HSlider


const PANEL_WIDTH := 330.0
const PANEL_MAX_HEIGHT := 640.0
const PAD := 8.0


func _ready() -> void:
	super()
	layer = 10
	_panel = PanelContainer.new()
	add_child(_panel)
	relayout.connect(_layout)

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


## Pinned to the top-right corner at a fixed on-screen size.
func _layout() -> void:
	var area := layer_size()
	var height := minf(PANEL_MAX_HEIGHT, area.y - 2.0 * PAD)
	_panel.position = Vector2(area.x - PANEL_WIDTH - PAD, PAD)
	_panel.size = Vector2(PANEL_WIDTH, height)


## Adds a resource to the picker, e.g. add_entry("Cindy", cindy.tuning).
func add_entry(label: String, res: Resource) -> void:
	_names.append(label)
	_resources.append(res)
	_picker.add_item(label)
	if _resources.size() == 1:
		_show(res)


func set_characters(defs: Array[CharacterDef]) -> void:
	for d in defs:
		add_entry(d.display_name, d.tuning)


func toggle() -> void:
	visible = not visible


func _on_character_picked(index: int) -> void:
	_show(_resources[index])


func _show(res: Resource) -> void:
	_current = res
	_sliders.clear()
	for child in _rows.get_children():
		child.queue_free()

	# Group headers are shown only if at least one slider follows (skips Resource's built-in groups).
	var pending_header := ""
	for prop in res.get_property_list():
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
	_status.text = res.resource_path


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
	slider.value = _current.get(prop_name)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size.x = 56
	value_label.text = _fmt(slider.value)
	row.add_child(value_label)

	slider.value_changed.connect(func(v: float) -> void:
		_current.set(prop_name, v)
		value_label.text = _fmt(v)
	)
	_sliders[prop_name] = slider


func _on_save() -> void:
	var path := _current.resource_path
	var err := TuningIO.save_explicit(_current, path)
	_status.text = ("Saved " + path) if err == OK else ("Save failed (%s). Run from the Godot editor to save." % error_string(err))


func _on_revert() -> void:
	var path := _current.resource_path
	var fresh := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if fresh == null:
		_status.text = "Could not reload " + path
		return
	for prop_name in _sliders:
		_current.set(prop_name, fresh.get(prop_name))
	_show(_current)
	_status.text = "Reverted to " + path


static func _fmt(v: float) -> String:
	return ("%.2f" % v) if absf(v) < 10.0 else ("%.0f" % v)

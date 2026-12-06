class_name StartScreen
extends CanvasLayer
## "Tap to play" screen for the browser build. The level waits underneath until the first
## tap, click or key press. That full tap is also what lets browsers (iPhone Safari
## especially, which only unlocks audio when a finger lifts) start the music right away.

signal dismissed

var _card: MessageCard
var _waiting := true


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.08, 0.15, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_card = MessageCard.new()
	add_child(_card)
	var touch := DisplayServer.is_touchscreen_available()
	_card.show_message("Cindy's Run", "Tap to play" if touch else "Click or press any key to play")
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	_card.layout_in(get_viewport().get_visible_rect().size)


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

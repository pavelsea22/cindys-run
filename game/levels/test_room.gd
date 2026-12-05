extends Node2D
## Feel-test room: placeholder blocks, Cindy on player 1, Baby Bear joins when player 2 presses jump.
## Keys: F1 tuning panel · T trails · 1 / 2 easy mode for player 1 / 2 · R reset positions · - / = debug text size.

const MAP: Array[String] = [
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                          === #####           #",
	"#                                                                              #",
	"#                                                      ===                     #",
	"#                                                                     #######  #",
	"#                 ###                              ===                         #",
	"#  1 2         #########                                                       #",
	"############################  ####   ####    ###################################",
	"############################  ####   ####    ###################################",
]

var players: Array[PlayerController] = []
var _level: AsciiLevel.Result
var _camera: SharedCamera
var _p2_source: DeviceInputSource
var _panel: TuningPanel
var _hud: Label
var _defs: Array[CharacterDef] = []


func _ready() -> void:
	_level = AsciiLevel.build(PackedStringArray(MAP))

	var backdrop := GridBackdrop.new()
	backdrop.area = _level.size
	add_child(backdrop)
	add_child(_level.root)

	_defs = [CharacterDef.cindy(), CharacterDef.baby_bear()]

	_camera = SharedCamera.new()
	add_child(_camera)
	_camera.set_level_bounds(Rect2(Vector2.ZERO, _level.size))
	_camera.make_current()

	_spawn(0, DeviceInputSource.for_player(0))
	_p2_source = DeviceInputSource.for_player(1)
	_camera.snap()

	var hud_layer := UnscaledLayer.new()
	add_child(hud_layer)
	_hud = Label.new()
	_hud.position = Vector2(8, 8)
	hud_layer.add_child(_hud)

	_panel = TuningPanel.new()
	add_child(_panel)
	_panel.set_characters(_defs)


func _spawn(index: int, source: InputSource) -> PlayerController:
	var p := PlayerController.create(_defs[index], source)
	p.position = _level.spawns.get(str(index + 1), Vector2(64, 64))
	p.kill_y = _level.size.y + 64
	add_child(p)
	players.append(p)
	_camera.targets.append(p)
	return p


func _physics_process(_dt: float) -> void:
	# Player 2 drops in when they press jump.
	if players.size() < 2:
		_p2_source.next_frame()
		if _p2_source.is_active():
			_spawn(1, _p2_source)


func _process(_dt: float) -> void:
	var lines := PackedStringArray()
	lines.append("F1 tuning   T trails   1/2 easy mode   R reset   -/= text size")
	lines.append("P1 Cindy: A/D + W/Space, or gamepad 1")
	lines.append("P2 Baby Bear: arrows + Up, or gamepad 2 (press jump to join)")
	for p in players:
		lines.append("%s  speed %4.0f, %4.0f  %s%s" % [
			p.character.display_name, p.velocity.x, p.velocity.y,
			"floor" if p.is_on_floor() else "air",
			"  EASY" if p.assists.enabled else "",
		])
	_hud.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F1:
			_panel.toggle()
		KEY_T:
			for p in players:
				p.show_trail = not p.show_trail
		KEY_1:
			_toggle_easy(0)
		KEY_2:
			_toggle_easy(1)
		KEY_MINUS:
			UnscaledLayer.adjust(get_tree(), 1.0 / 1.15)
		KEY_EQUAL:
			UnscaledLayer.adjust(get_tree(), 1.15)
		KEY_R:
			for p in players:
				p.respawn()
			_camera.snap()


func _toggle_easy(index: int) -> void:
	if index < players.size():
		players[index].assists.enabled = not players[index].assists.enabled

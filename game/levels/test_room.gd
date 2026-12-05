extends Node2D
## Feel-test room: placeholder blocks, Cindy on player 1, Baby Bear joins when player 2 presses jump.
## Keys: F1 tuning panel · T trails · 1 / 2 easy mode for player 1 / 2 · R reset positions · - / = debug text size
## · C start/stop recording a replay (saved to tests/replays/).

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

## Set false before adding to the tree to spawn players yourself (replays, tests).
var auto_spawn := true
var players: Array[PlayerController] = []
var recorder := ReplayRecorder.new()
var _status := ""
var _status_until := 0.0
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

	if auto_spawn:
		spawn_player(0, DeviceInputSource.for_player(0))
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


## Adds a player. Defaults: Cindy for index 0, Baby Bear for 1, at that index's spawn point.
func spawn_player(index: int, source: InputSource, def: CharacterDef = null, at: Variant = null, easy: bool = false) -> PlayerController:
	var p := PlayerController.create(def if def else _defs[index], source)
	p.position = at if at != null else _level.spawns.get(str(index + 1), Vector2(64, 64))
	p.kill_y = _level.size.y + 64
	p.assists.enabled = easy
	add_child(p)
	players.append(p)
	_camera.targets.append(p)
	if players.size() == 1:
		_camera.snap()
	return p


func _physics_process(_dt: float) -> void:
	# Player 2 drops in when they press jump (not mid-recording: joins aren't recorded).
	if _p2_source and players.size() < 2 and not recorder.is_active():
		_p2_source.next_frame()
		if _p2_source.is_active():
			spawn_player(1, _p2_source)
	if recorder.is_active() and recorder.is_full():
		_stop_recording()


func _process(_dt: float) -> void:
	var lines := PackedStringArray()
	lines.append("F1 tuning   T trails   1/2 easy mode   R reset   -/= text size   C record replay")
	lines.append("P1 Cindy: A/D + W/Space, or gamepad 1")
	lines.append("P2 Baby Bear: arrows + Up, or gamepad 2 (press jump to join)")
	for p in players:
		lines.append("%s  speed %4.0f, %4.0f  %s%s" % [
			p.character.display_name, p.velocity.x, p.velocity.y,
			"floor" if p.is_on_floor() else "air",
			"  EASY" if p.assists.enabled else "",
		])
	if recorder.is_active():
		lines.append("[REC] %.1f s   press C to stop and save" % recorder.elapsed())
	elif Time.get_ticks_msec() / 1000.0 < _status_until:
		lines.append(_status)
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
		KEY_C:
			if recorder.is_active():
				_stop_recording()
			else:
				recorder.start(players, scene_file_path)
		KEY_MINUS:
			UnscaledLayer.adjust(get_tree(), 1.0 / 1.15)
		KEY_EQUAL:
			UnscaledLayer.adjust(get_tree(), 1.15)
		KEY_R:
			if recorder.is_active():
				return  # a reset mid-recording isn't captured
			for p in players:
				p.respawn()
			_camera.snap()


func _stop_recording() -> void:
	var data := recorder.stop()
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	var path := Replay.DIR.path_join("rec_%s.json" % stamp)
	var err := Replay.save_file(data, path)
	if err != OK:
		path = "user://rec_%s.json" % stamp
		err = Replay.save_file(data, path)
	_set_status(("Saved %s - rename it to describe the move" % path) if err == OK else ("Could not save replay (%s)" % error_string(err)))


func _set_status(text: String) -> void:
	_status = text
	_status_until = Time.get_ticks_msec() / 1000.0 + 6.0


func _toggle_easy(index: int) -> void:
	if recorder.is_active():
		return  # easy mode isn't recorded mid-run
	if index < players.size():
		players[index].assists.enabled = not players[index].assists.enabled

class_name ReplayRecorder
extends RefCounted
## Records every player in a room: resets them to their spawn, lets them settle,
## then captures each tick's input and resulting position.

const MAX_SECONDS := 60.0

var level_path: String
var _players: Array[PlayerController] = []
var _sources: Array[RecordingInputSource] = []
var _paths: Array[PackedVector2Array] = []
## Where each player stood when recording began. Not spawn_position: a checkpoint can move
## that mid-run, and easy mode can respawn a player next to their partner instead.
var _starts: Array[Vector2] = []
var _callbacks: Array[Callable] = []
var _active := false


func is_active() -> bool:
	return _active


func start(players: Array[PlayerController], p_level_path: String) -> void:
	level_path = p_level_path
	_players = players.duplicate()
	_sources.clear()
	_paths.clear()
	_starts.clear()
	_callbacks.clear()
	for i in _players.size():
		var p := _players[i]
		p.respawn()
		_starts.append(p.global_position)
		var src := RecordingInputSource.wrap(p.input_source, Replay.SETTLE_TICKS)
		p.input_source = src
		_sources.append(src)
		_paths.append(PackedVector2Array())
		var cb := _on_stepped.bind(i)
		p.stepped.connect(cb)
		_callbacks.append(cb)
	_active = true


## Seconds of input captured so far (excludes the settle ticks).
func elapsed() -> float:
	return 0.0 if _sources.is_empty() else _sources[0].frames.size() / float(Engine.physics_ticks_per_second)


func is_full() -> bool:
	return elapsed() >= MAX_SECONDS


## Stops recording, gives players their original input back, and returns the replay data.
func stop() -> Dictionary:
	var tuning := {}
	var players_data: Array = []
	for i in _players.size():
		var p := _players[i]
		p.stepped.disconnect(_callbacks[i])
		p.input_source = _sources[i].inner
		tuning[p.character.id] = Replay.tuning_snapshot(p.character.tuning)
		var frames := _sources[i].frames
		var path := _paths[i]
		# Keep frames and path the same length (a stop can land between the two).
		var n := mini(frames.size(), path.size())
		players_data.append({
			"character": p.character.id,
			"easy": p.assists.enabled,
			"walk": p.assists.auto_walk,
			"start": [_starts[i].x, _starts[i].y],
			"frames": Replay.encode_frames(frames.slice(0, n)),
			"path": Replay.encode_path(path.slice(0, n)),
		})
	_active = false
	return {"version": Replay.VERSION, "level": level_path, "tuning": tuning, "story": GameSettings.story, "players": players_data}


func _on_stepped(_frame: InputFrame, pos: Vector2, index: int) -> void:
	# Only ticks whose input was recorded (i.e. after settling) get a path point.
	if _sources[index].frames.size() > _paths[index].size():
		_paths[index].append(pos)

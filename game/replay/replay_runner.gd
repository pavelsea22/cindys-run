class_name ReplayRunner
extends Node
## Plays a replay back in its real level, with real collision, and collects each player's path.
## Add it to the tree; await `finished`, which carries one PackedVector2Array per player.

signal finished(paths: Array)

var replay: Dictionary
var room: Node
## Set when finished: one PackedVector2Array per player.
var result: Array = []

var _paths: Array[PackedVector2Array] = []
var _ticks: Array[int] = []
var _needed: Array[int] = []
var _done := false
var _story_before := false


static func create(p_replay: Dictionary) -> ReplayRunner:
	var r := ReplayRunner.new()
	r.replay = p_replay
	r.name = "ReplayRunner"
	return r


func _ready() -> void:
	# Piggy is there only if she was when it was recorded.
	_story_before = GameSettings.story
	GameSettings.story = bool(replay.get("story", false))
	room = load(replay.level).instantiate()
	room.auto_spawn = false
	add_child(room)

	var players: Array = replay.players
	for i in players.size():
		var pd: Dictionary = players[i]
		var frames: Array[InputFrame] = []
		for t in Replay.SETTLE_TICKS:
			frames.append(InputFrame.new())
		frames.append_array(Replay.decode_frames(pd.frames))
		var start := Vector2(float(pd.start[0]), float(pd.start[1]))
		var p: PlayerController = room.spawn_player(i, ReplayInputSource.from_frames(frames), CharacterDef.by_id(pd.character), start, bool(pd.easy), bool(pd.get("walk", false)))
		_paths.append(PackedVector2Array())
		_ticks.append(0)
		_needed.append(pd.frames.size())
		p.stepped.connect(_on_stepped.bind(i))

	if players.is_empty():
		_finish.call_deferred()


func _on_stepped(_frame: InputFrame, pos: Vector2, index: int) -> void:
	_ticks[index] += 1
	if _ticks[index] > Replay.SETTLE_TICKS and _paths[index].size() < _needed[index]:
		_paths[index].append(pos)
	for i in _paths.size():
		if _paths[i].size() < _needed[i]:
			return
	_finish()


func _exit_tree() -> void:
	GameSettings.story = _story_before


func _finish() -> void:
	if _done:
		return
	_done = true
	result = _paths
	finished.emit(_paths)

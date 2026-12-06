class_name Replay
extends RefCounted
## The replay file format: recorded inputs plus the expected path of every player.
##
## {
##   "version": 1,
##   "level": "res://game/levels/test_room.tscn",
##   "tuning": {"cindy": {"run_speed": 160.0, ...}, ...},   # values at record time
##   "players": [
##     {"character": "cindy", "easy": false, "start": [x, y],
##      "frames": [[move_x, jump_pressed 0/1, jump_held 0/1], ...],   # one per tick
##      "path": [[x, y], ...]}                                         # one per tick
##   ]
## }
##
## Every player first stands still for SETTLE_TICKS ticks; frames and path start after that.

const VERSION := 1
const SETTLE_TICKS := 10
const DIR := "res://tests/replays/"
## Max distance in pixels between the expected and actual position on any tick.
const TOLERANCE := 2.0


static func encode_frames(frames: Array[InputFrame]) -> Array:
	var out: Array = []
	for f in frames:
		out.append([snappedf(f.move_x, 0.001), 1 if f.jump_pressed else 0, 1 if f.jump_held else 0])
	return out


static func decode_frames(encoded: Array) -> Array[InputFrame]:
	var out: Array[InputFrame] = []
	for e in encoded:
		out.append(InputFrame.make(float(e[0]), int(e[1]) == 1, int(e[2]) == 1))
	return out


static func encode_path(path: PackedVector2Array) -> Array:
	var out: Array = []
	for p in path:
		out.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
	return out


static func decode_path(encoded: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e in encoded:
		out.append(Vector2(float(e[0]), float(e[1])))
	return out


## Every tunable float on a MovementTuning, by name.
static func tuning_snapshot(tuning: MovementTuning) -> Dictionary:
	var out := {}
	for prop in tuning.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.type == TYPE_FLOAT:
			out[String(prop.name)] = tuning.get(prop.name)
	return out


## Human-readable list of tuning values that differ between a recording and now.
static func tuning_changes(recorded: Dictionary, current: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key in recorded:
		if current.has(key) and not is_equal_approx(float(recorded[key]), float(current[key])):
			out.append("%s %s -> %s" % [key, recorded[key], current[key]])
	return out


## Compares expected and actual paths. Returns {"ok": bool, "message": String}.
static func compare_paths(expected: PackedVector2Array, actual: PackedVector2Array, tolerance: float = TOLERANCE) -> Dictionary:
	if actual.size() < expected.size():
		return {"ok": false, "message": "replay ended after %d of %d ticks" % [actual.size(), expected.size()]}
	for i in expected.size():
		var d := expected[i].distance_to(actual[i])
		if d > tolerance:
			return {"ok": false, "message": "drifted %.1f px at tick %d (%.2f s): expected (%.1f, %.1f), got (%.1f, %.1f)" % [
				d, i, i / 60.0, expected[i].x, expected[i].y, actual[i].x, actual[i].y]}
	return {"ok": true, "message": ""}


static func list_files(dir: String = DIR) -> PackedStringArray:
	var out := PackedStringArray()
	for name in DirAccess.get_files_at(dir):
		if name.ends_with(".json"):
			out.append(dir.path_join(name))
	out.sort()
	return out


static func load_file(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Not a replay file: %s" % path)
		return {}
	return data


## Writes a replay with one tick per line, so diffs stay readable.
static func save_file(data: Dictionary, path: String) -> Error:
	var lines := PackedStringArray()
	lines.append("{")
	lines.append('\t"version": %d,' % int(data.get("version", VERSION)))
	lines.append('\t"level": %s,' % JSON.stringify(data.get("level", "")))
	lines.append('\t"tuning": %s,' % JSON.stringify(data.get("tuning", {}), "", true))
	lines.append('\t"players": [')
	var players: Array = data.get("players", [])
	for pi in players.size():
		var p: Dictionary = players[pi]
		lines.append("\t\t{")
		lines.append('\t\t\t"character": %s,' % JSON.stringify(p.character))
		lines.append('\t\t\t"easy": %s,' % JSON.stringify(p.easy))
		if p.get("walk", false):
			lines.append('\t\t\t"walk": true,')
		lines.append('\t\t\t"start": %s,' % JSON.stringify(p.start))
		for key in ["frames", "path"]:
			var rows: Array = p[key]
			if key == "frames":
				rows = encode_frames(decode_frames(rows))  # normalizes 0/1 flags after a JSON round trip
			lines.append('\t\t\t"%s": [' % key)
			for ri in rows.size():
				lines.append("\t\t\t\t%s%s" % [JSON.stringify(rows[ri]), "," if ri < rows.size() - 1 else ""])
			lines.append("\t\t\t]%s" % ("," if key == "frames" else ""))
		lines.append("\t\t}%s" % ("," if pi < players.size() - 1 else ""))
	lines.append("\t]")
	lines.append("}")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines) + "\n")
	return OK

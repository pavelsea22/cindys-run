extends GutTest
## One test per recorded replay in this folder. Each replays the recorded inputs in the real
## level and checks every player's path against the recording, within Replay.TOLERANCE px.
##
## A failure here means the feel changed. If that was intended, run scripts/rerecord_replays.sh
## and commit the updated .json files together with the change.


func _replay_files() -> Array:
	var files: Array = Array(Replay.list_files())
	return files if not files.is_empty() else ["<none>"]


func test_replay(path: String = use_parameters(_replay_files())) -> void:
	if path == "<none>":
		pending("No replays recorded yet. Press C in the test room to record one.")
		return

	var data := Replay.load_file(path)
	assert_false(data.is_empty(), "could not read %s" % path)
	if data.is_empty():
		return

	var runner := ReplayRunner.create(data)
	add_child_autofree(runner)
	await wait_for_signal(runner.finished, 120)

	var players: Array = data.players
	assert_eq(runner.result.size(), players.size(), path.get_file())
	for i in mini(players.size(), runner.result.size()):
		var expected := Replay.decode_path(players[i].path)
		var r := Replay.compare_paths(expected, runner.result[i])
		var msg := "%s, %s: %s" % [path.get_file(), players[i].character, r.message]
		if not r.ok:
			var recorded: Dictionary = data.tuning.get(players[i].character, {})
			var current := Replay.tuning_snapshot(CharacterDef.by_id(players[i].character).tuning)
			var changes := Replay.tuning_changes(recorded, current)
			if not changes.is_empty():
				msg += "\n    tuning changed since recording: " + ", ".join(changes)
			msg += "\n    if this change is intended: scripts/rerecord_replays.sh"
		assert_true(r.ok, msg)

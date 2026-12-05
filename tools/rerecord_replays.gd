extends SceneTree
## Re-simulates replay files from their recorded inputs and overwrites the expected paths
## and tuning snapshots. Run via scripts/rerecord_replays.sh. This is how a feel change is
## approved: re-record, look at the diff, commit both together.
##
## Usage: godot --headless --path . -s tools/rerecord_replays.gd [-- file.json ...]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var files: Array = Array(OS.get_cmdline_user_args())
	if files.is_empty():
		files = Array(Replay.list_files())
	if files.is_empty():
		print("No replay files in %s" % Replay.DIR)
		quit()
		return

	for path in files:
		var data := Replay.load_file(path)
		if data.is_empty():
			continue
		var runner := ReplayRunner.create(data)
		root.add_child(runner)
		await runner.finished
		await physics_frame  # leave the runner's signal before touching it

		var tuning := {}
		var players: Array = data.players
		for i in players.size():
			players[i].path = Replay.encode_path(runner.result[i])
			var id: String = players[i].character
			tuning[id] = Replay.tuning_snapshot(CharacterDef.by_id(id).tuning)
		data.tuning = tuning
		var err := Replay.save_file(data, path)
		print("%s %s" % ["Re-recorded" if err == OK else "FAILED", path])

		runner.queue_free()
		await physics_frame
		await physics_frame
	quit()

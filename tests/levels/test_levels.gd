extends GutTest
## Checks every level scene (game/levels/level_*.tscn): it has what a level needs, and the
## autopilot can finish it with each character's current tuning.

const LEVEL_DIR := "res://game/levels/"


func _levels() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(LEVEL_DIR):
		if f.begins_with("level_") and f.ends_with(".tscn"):
			out.append(LEVEL_DIR.path_join(f))
	out.sort()
	return out


func _load(path: String) -> Level:
	var level: Level = load(path).instantiate()
	level.auto_spawn = false
	add_child_autofree(level)
	return level


func test_there_is_at_least_one_level() -> void:
	assert_gt(_levels().size(), 0)


func test_level_has_spawns_checkpoint_and_exit(path: String = use_parameters(_levels())) -> void:
	var level := _load(path)
	assert_has(level.spawns, "1", "%s: needs a Spawn1 marker" % path)
	assert_has(level.spawns, "2", "%s: needs a Spawn2 marker" % path)
	assert_gt(level._checkpoints.size(), 0, "%s: needs at least one checkpoint" % path)
	assert_eq(level._exits.size(), 1, "%s: needs exactly one exit" % path)
	var ground := level.get_node("Ground") as TileMapLayer
	for key in level.spawns:
		var feet: Vector2 = level.spawns[key] + Vector2(0, PlayerController.HITBOX.y / 2.0 + 4)
		var cell := ground.local_to_map(ground.to_local(feet))
		assert_ne(ground.get_cell_source_id(cell), -1, "%s: spawn %s should stand on ground" % [path, key])


func test_autopilot_finishes_level_as_cindy(path: String = use_parameters(_levels())) -> void:
	await _assert_autopilot_finishes(path, "cindy")


func test_autopilot_finishes_level_as_baby_bear(path: String = use_parameters(_levels())) -> void:
	await _assert_autopilot_finishes(path, "baby_bear")


## Level 1 with the Story setting on: the bots must also talk their way past Piggy.
func test_story_level_one_button_finishes() -> void:
	GameSettings.story = true
	await _assert_one_button_finishes("res://game/levels/level_01.tscn", "cindy")
	GameSettings.story = false


func test_story_level_autopilot_finishes() -> void:
	GameSettings.story = true
	await _assert_autopilot_finishes("res://game/levels/level_01.tscn", "cindy")
	GameSettings.story = false


func test_one_button_finishes_level_as_cindy(path: String = use_parameters(_levels())) -> void:
	await _assert_one_button_finishes(path, "cindy")


func test_one_button_finishes_level_as_baby_bear(path: String = use_parameters(_levels())) -> void:
	await _assert_one_button_finishes(path, "baby_bear")


## Easy mode with the walk assist, played by a bot that only taps jump when it has stopped.
func _assert_one_button_finishes(path: String, character: String) -> void:
	var level := _load(path)
	var bot := OneButtonBot.new()
	bot.player = level.spawn_player(0, bot, CharacterDef.by_id(character), null, true, true)
	var falls := [0]
	bot.player.respawned.connect(func() -> void: falls[0] += 1)
	await wait_for_signal(level.completed, 120)
	assert_true(level.is_complete, "%s: one-button %s didn't reach the exit (stopped at x=%.0f)" % [
		path, character, bot.player.global_position.x])
	assert_eq(falls[0], 0, "%s: one-button %s fell %d times" % [path, character, falls[0]])


func _assert_autopilot_finishes(path: String, character: String) -> void:
	var level := _load(path)
	var pilot := Autopilot.create(level.get_node("Ground"))
	pilot.player = level.spawn_player(0, pilot, CharacterDef.by_id(character))
	await wait_for_signal(level.completed, 90)
	assert_true(level.is_complete, "%s: autopilot as %s didn't reach the exit (stopped at x=%.0f)" % [
		path, character, pilot.player.global_position.x])

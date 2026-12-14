class_name Level
extends Node2D
## Shared gameplay for every level: players and joining, the shared camera, checkpoints,
## the exit, the pull-along bubble, story conversations (Piggy), snakes, monkeys, throwing at them, boss fights, HUD, tuning panel and
## replay recording.
##
## Tile levels: a TileMapLayer named "Ground", Marker2D nodes "Spawn1"/"Spawn2",
## Checkpoint and Exit nodes anywhere below. Code-built rooms override _build().
##
## Keys: Esc menu · F1 tuning panel · T trails · 1 / 2 easy mode · R reset (or replay after the exit)
## · - / = debug text size · C start/stop recording a replay · L next scene (levels and test room)
## · M show/hide touch controls (they show by themselves on touch screens) · N music on/off
## · B / V / G straight to the dragon / snowman / gorilla.

signal completed

const TILE := 32
## Seconds a player must stay out of camera reach before becoming a bubble.
const BUBBLE_DELAY := 0.5
## Player 2 can drop in (press jump) only this long after a level starts, so a stray Up
## press later on (e.g. answering Piggy with the arrow keys) doesn't bring Baby Bear in.
## The touch 2P switch is deliberate and works any time.
const JOIN_SECONDS := 10.0
## A new bubble appears this far from the leader (on screen), then floats in.
const BUBBLE_START_DISTANCE := 420.0
## Where the B, V and G shortcuts go.
const DRAGON_LEVEL := "res://game/levels/level_02.tscn"
const SNOWMAN_LEVEL := "res://game/levels/level_03.tscn"
const GORILLA_LEVEL := "res://game/levels/level_04.tscn"
const SKY_COLOR := Color(0.62, 0.86, 0.96)
## Camera zoom while touch controls are showing: phones are small, so show less, bigger.
const TOUCH_ZOOM := 1.6
## Scenes the L key cycles through.
const LEVELS := ["res://game/levels/level_01.tscn", "res://game/levels/level_02.tscn", "res://game/levels/level_03.tscn",
	"res://game/levels/level_04.tscn"]
const SCENES := ["res://game/levels/level_01.tscn", "res://game/levels/level_02.tscn", "res://game/levels/level_03.tscn",
	"res://game/levels/level_04.tscn",
	"res://game/levels/test_room.tscn", "res://game/levels/carrot_lab.tscn"]

@export var level_name := "Level"
@export var sky_color := SKY_COLOR
## Trees behind the level instead of clouds.
@export var jungle := false
## Painted meadow ground, platforms and plants over the tilemaps.
@export var meadow := false
@export_enum("None", "Canyon", "Alpine") var landscape: int = 0

## Set false before adding to the tree to spawn players yourself (replays, tests).
var auto_spawn := true
var players: Array[PlayerController] = []
var recorder := ReplayRecorder.new()
## World-space area the camera may show; set by _build().
var bounds := Rect2(0, 0, 960, 540)
## Spawn markers: "1" -> position of player 1's hitbox center, and so on.
var spawns: Dictionary = {}
## Shared respawn point once any player touches a checkpoint.
var checkpoint: Checkpoint = null
var is_complete := false
var elapsed := 0.0
## Show per-player speed on the HUD (the test room turns this on).
var debug_readout := false
## Show "Tap to play" before the level starts. On by default in the browser, once per visit.
var show_start_screen := OS.has_feature("web") and not _start_screen_seen
static var _start_screen_seen := false
## Set by a boss shortcut, so the level it loads starts at the fight.
static var start_at_boss := ""
var _complete_at := 0.0

var _camera: SharedCamera
var _p2_source: InputSource
## Player 2's input this tick while they haven't joined: lets the arrow keys answer in a
## conversation without joining.
var _p2_idle_frame: InputFrame = null
var _panel: TuningPanel
var _touch: TouchControls
var _menu: GameMenu
var _hud: Label
var _banner: MessageCard
var _hud_layer: UnscaledLayer
var _defs: Array[CharacterDef] = []
var _status := ""
var _status_until := 0.0
var _behind_time: Dictionary = {}  # PlayerController -> seconds out of reach
var _checkpoints: Array[Checkpoint] = []
var _snakes: Array[Snake] = []
var _monkeys: Array[Monkey] = []
var _coconuts: Array[Coconut] = []
var _throws: EnemyThrows
var _exits: Array[LevelExit] = []
## Story: Piggy (if this level has her), the conversation going on, who is talking.
var _piggy: Piggy = null
var _talk: Conversation = null
var _talker: PlayerController = null
var _bubbles: SpeechBubbles
## The boss fight, in a level that has a Boss.
var battle: BossBattle = null


func _ready() -> void:
	RenderingServer.set_default_clear_color(sky_color)  # beyond the level's edges (e.g. a phone held upright)
	_build()
	_defs = [CharacterDef.cindy(), CharacterDef.baby_bear()]

	for node in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		if is_ancestor_of(node):
			_checkpoints.append(node)
			node.reached.connect(_on_checkpoint_reached)
	for node in get_tree().get_nodes_in_group(Snake.GROUP):
		if is_ancestor_of(node):
			_snakes.append(node)
	for node in get_tree().get_nodes_in_group(Monkey.GROUP):
		if is_ancestor_of(node):
			_monkeys.append(node)
	_throws = EnemyThrows.new()
	_throws.enemies.append_array(_snakes)
	_throws.enemies.append_array(_monkeys)
	add_child(_throws)
	for node in get_tree().get_nodes_in_group(LevelExit.GROUP):
		if is_ancestor_of(node):
			_exits.append(node)
	for node in get_tree().get_nodes_in_group(Piggy.GROUP):
		if is_ancestor_of(node):
			_piggy = node

	for node in get_tree().get_nodes_in_group(Boss.GROUP):
		if is_ancestor_of(node):
			battle = BossBattle.create(node)
			add_child(battle)
			battle.won.connect(_on_boss_beaten)

	_camera = SharedCamera.new()
	add_child(_camera)
	_camera.set_level_bounds(bounds)
	_camera.make_current()

	if auto_spawn:
		GameSettings.load_once()
		# Each player listens to their keyboard half, their gamepad and their touch buttons.
		_touch = TouchControls.new()
		add_child(_touch)
		_touch.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
		_touch.next_level_requested.connect(_next_scene)
		_touch.two_player_changed.connect(_on_touch_two_player_changed)
		_touch.visibility_changed.connect(_apply_touch_zoom)
		_touch.music_toggled.connect(_toggle_music)
		_apply_touch_zoom()
		_touch.easy_requested.connect(_toggle_easy)
		_menu = GameMenu.new()
		add_child(_menu)
		_menu.easy_requested.connect(_toggle_easy)
		_menu.music_toggled.connect(_toggle_music)
		_menu.carrot_changed.connect(_set_carrot_seconds)
		_menu.story_toggled.connect(_toggle_story)
		_menu.trails_toggled.connect(_toggle_trails)
		_menu.boss_requested.connect(go_to_boss)
		_touch.menu_requested.connect(func() -> void:
			_touch.state.release_all()  # a finger held when the menu opens shouldn't stick
			_menu.open())
		_touch.visibility_changed.connect(func() -> void: _menu.show_corner_button = not _touch.shown)
		_menu.show_corner_button = not _touch.shown
		_refresh_menu()
		_touch.show_easy_modes(GameSettings.easy_modes)
		var p1_source := MergedInputSource.of([DeviceInputSource.for_player(0), TouchInputSource.create(_touch.state, 0)])
		spawn_player(0, p1_source).assists.set_mode(GameSettings.easy_modes[0])
		_p2_source = MergedInputSource.of([DeviceInputSource.for_player(1), TouchInputSource.create(_touch.state, 1)])
		_camera.snap()

	if start_at_boss != "" and scene_file_path == start_at_boss:
		start_at_boss = ""
		skip_to_boss()

	var hud_layer := UnscaledLayer.new()
	_hud_layer = hud_layer
	add_child(hud_layer)
	_hud = Label.new()
	_hud.position = Vector2(8, 8)
	hud_layer.add_child(_hud)
	_banner = MessageCard.new()
	hud_layer.add_child(_banner)
	hud_layer.relayout.connect(func() -> void: _banner.layout_in(hud_layer.layer_size()))

	if show_start_screen and auto_spawn:
		_start_screen_seen = true
		var start := StartScreen.new()
		add_child(start)
		process_mode = Node.PROCESS_MODE_DISABLED  # everything waits; the start screen still runs
		start.dismissed.connect(func() -> void: process_mode = Node.PROCESS_MODE_INHERIT)

	if _piggy:
		_piggy.set_enabled(GameSettings.story)
		_bubbles = SpeechBubbles.new()
		add_child(_bubbles)
		_bubbles.option_tapped.connect(func(i: int) -> void:
			if _talk:
				_talk.pick(i))
		_bubbles.line_tapped.connect(func() -> void:
			if _talk:
				_talk.tap())

	_panel = TuningPanel.new()
	add_child(_panel)
	_panel.set_characters(_defs)
	_panel.add_entry("Carrot power", load(Carrot.TUNING_PATH))
	_panel.visible = false


## Builds the level's geometry and sets `bounds` and `spawns`. Default: read the "Ground"
## TileMapLayer and the Spawn markers, and paint a sky behind them.
func _build() -> void:
	var ground := get_node_or_null("Ground") as TileMapLayer
	if ground and ground.tile_set:
		var used := ground.get_used_rect()
		var cell := Vector2(ground.tile_set.tile_size) * ground.scale
		bounds = Rect2(ground.position + Vector2(used.position) * cell, Vector2(used.size) * cell)
	for i in 4:
		var marker := get_node_or_null("Spawn%d" % (i + 1)) as Node2D
		if marker:
			spawns[str(i + 1)] = marker.position
	var sky := ColorRect.new()
	sky.color = sky_color
	sky.position = bounds.position - Vector2(TILE, TILE) * 4
	sky.size = bounds.size + Vector2(TILE, TILE) * 8
	sky.z_index = -100
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	move_child(sky, 0)
	if ground:
		# Composite scenery and actors together, below meters (z 10) and UI layers.
		var pixels: ColorRect = ColorRect.new()
		pixels.name = "PixelWorld"
		pixels.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pixels.z_index = 9
		pixels.position = sky.position
		pixels.size = sky.size
		var effect: ShaderMaterial = ShaderMaterial.new()
		effect.shader = preload("res://game/levels/pixel_world.gdshader")
		pixels.material = effect
		add_child(pixels)
	var backdrop: Node2D = JungleBackdrop.create(bounds) if jungle \
			else Clouds.create(bounds, hash(scene_file_path))
	add_child(backdrop)
	move_child(backdrop, 1)
	var art := "jungle" if jungle else ("meadow" if meadow else "")
	if landscape != 0:
		art = "meadow"
		add_child(Landscape.create(bounds, landscape == 2))
	if jungle:
		add_child(Landscape.canopy(bounds))
	if art != "" and ground and ground.tile_set:
		var palette: ShaderMaterial
		if landscape != 0:
			palette = ShaderMaterial.new()
			palette.shader = preload("res://game/levels/terrain.gdshader")
			palette.set_shader_parameter("winter", landscape == 2)
		for node in GroundSkin.create(ground, get_node_or_null("Decor") as TileMapLayer, art, hash(scene_file_path)):
			if palette:
				node.material = palette
			add_child(node)


## Adds a player. Defaults: Cindy for index 0, Baby Bear for 1, at that index's spawn point
## (or the active checkpoint, for a player who joins later).
func spawn_player(index: int, source: InputSource, def: CharacterDef = null, at: Variant = null, easy: bool = false, walk: bool = false) -> PlayerController:
	var p := PlayerController.create(def if def else _defs[index], source)
	if at != null:
		p.position = at
	elif checkpoint:
		p.position = checkpoint.respawn_position()
	else:
		p.position = spawns.get(str(index + 1), Vector2(64, 64))
	p.kill_y = bounds.end.y + 64
	p.assists.enabled = easy
	p.assists.auto_walk = walk
	p.show_trail = GameSettings.trails
	p.respawn_point = _respawn_point_for.bind(p)
	p.died.connect(_on_player_died.bind(p))
	if battle:
		p.respawned.connect(battle.reset_player.bind(p))
	p.frozen = _talk != null  # joining mid-conversation: wait like everyone else
	add_child(p)
	p.reset_physics_interpolation()
	players.append(p)
	_camera.targets.append(p)
	if players.size() == 1:
		_camera.snap()
	return p


## Takes a player out of the level (camera, exit and bubble rules stop counting them).
func remove_player(p: PlayerController) -> void:
	players.erase(p)
	_camera.targets.erase(p)
	_behind_time.erase(p)
	p.queue_free()


func _physics_process(dt: float) -> void:
	if is_complete:
		# A fresh jump press (after a short pause) goes on to the next level.
		for p in players:
			if p.last_frame.jump_pressed and elapsed - _complete_at > 0.8:
				get_tree().change_scene_to_file(Level.after_completing(scene_file_path))
				return
		elapsed += dt
		return

	elapsed += dt
	# Player 2 drops in when they press jump early in the level (see JOIN_SECONDS).
	_p2_idle_frame = null
	if _p2_source and players.size() < 2:
		var f := _p2_source.next_frame()
		if can_join() and _p2_source.is_active():
			spawn_player(1, _p2_source).assists.set_mode(GameSettings.easy_modes[1])
		elif not recorder.is_active():  # not recorded, so it mustn't steer a recorded talk
			_p2_idle_frame = f
	if recorder.is_active() and recorder.is_full():
		_stop_recording()

	_update_story()
	_update_snakes(dt)
	_update_monkeys(dt)
	_throws.step(dt, players, battle)
	_update_battle(dt)
	if _touch:
		_touch.show_throw(_throws.anyone_in_range(players) or (battle != null and battle.anyone_fighting()))
	_update_bubbles(dt)
	_check_exit()


# --- Checkpoints, respawning, exit ---------------------------------------------------------

func _on_checkpoint_reached(cp: Checkpoint, _player: PlayerController) -> void:
	if cp == checkpoint:
		return
	if checkpoint:
		checkpoint.set_active(false)
	checkpoint = cp
	cp.set_active(true)
	for p in players:
		p.spawn_position = cp.respawn_position()
	_set_status("Checkpoint!")


## A death: the funeral march plays, and either a tombstone pops up where they last stood (a
## fall) or, after a snake bite or a lost boss fight, they turn into an angel and float up.
## A player gets one tombstone at a time; falling again moves it.
func _on_player_died(at: Vector2, p: PlayerController) -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_funeral_march()
	if p.is_dying():
		var angel := Ascension.create(p.character.angel_sheet)
		angel.position = Vector2(p.global_position.x, at.y)
		add_child(angel)
		return
	var old := get_node_or_null(_tombstone_name(p))
	if old:
		old.name = "OldTombstone"
		old.queue_free()
	var stone := Tombstone.create(p.character.display_name)
	stone.name = _tombstone_name(p)
	stone.position = at
	add_child(stone)


func _tombstone_name(p: PlayerController) -> String:
	return "Tombstone_" + p.character.id


func _respawn_point_for(p: PlayerController) -> Vector2:
	if p.assists.enabled and p.assists.respawn_near_partner:
		for other in players:
			if other != p and not other.is_bubbled() and not other.is_dying() and other.is_on_floor():
				return other.global_position
	return p.spawn_position


func _check_exit() -> void:
	if _exits.is_empty() or players.is_empty():
		return
	for exit in _exits:
		var all_in := true
		for p in players:
			if p.is_bubbled() or not exit.contains(p):
				all_in = false
				break
		if all_in:
			_complete()
			return


func _complete() -> void:
	is_complete = true
	_complete_at = elapsed
	for p in players:
		p.frozen = true  # stand still, walk assist included
	var total := int(_complete_at)
	var touching := _touch != null and _touch.shown
	if _touch:
		_touch.hide_portrait_hint()  # don't stack two cards
	var verb := "Tap" if touching else "Press"
	var time := "Time %d:%02d" % [total / 60, total % 60]
	var i := LEVELS.find(scene_file_path)
	if i == LEVELS.size() - 1:
		_banner.show_message("You did it!", "%s\nYou finished all %d levels!\n%s jump to play again from Level 1" % [time, LEVELS.size(), verb])
	elif i >= 0:
		_banner.show_message("Level complete!", "%s\n%s jump for Level %d" % [time, verb, i + 2])
	else:
		_banner.show_message("Level complete!", "%s\n%s jump to play again" % [time, verb])
	_banner.layout_in(_hud_layer.layer_size())
	completed.emit()


# --- Snakes -----------------------------------------------------------------------------------

## Landing on a snake kills it, with a little bounce. Anyone who touches one otherwise is bitten: they float up as an angel, as in a boss fight, and respawn.
func _update_snakes(dt: float) -> void:
	for snake in _snakes:
		snake.step(dt, players)
		for p in players:
			if p.is_bubbled() or p.is_dying():
				continue
			if snake.stomped_by(p.global_position, p.velocity, p.is_on_floor()):
				snake.kill()
				var t := p.character.tuning
				p.velocity.y = -sqrt(2.0 * t.gravity() * t.stomp_bounce_height)
			elif snake.bites(p.global_position):
				snake.strike()
				p.die(Ascension.DURATION if p.character.angel_sheet else 0.0)
				_set_status("%s was bitten!" % p.character.display_name)


# --- Monkeys ----------------------------------------------------------------------------------

## Monkeys throw at the nearest player in range; a coconut on the head sends them up as an angel.
func _update_monkeys(dt: float) -> void:
	for monkey in _monkeys:
		var nut := monkey.step(dt, _monkey_target(monkey))
		if nut:
			add_child(nut)
			nut.reset_physics_interpolation()
			_coconuts.append(nut)
	for nut: Coconut in _coconuts.duplicate():
		nut.step(dt)
		for p in players:
			if not p.is_bubbled() and not p.is_dying() and nut.hits(p.global_position):
				nut.burst()
				p.die(Ascension.DURATION if p.character.angel_sheet else 0.0)
				_set_status("%s was bonked!" % p.character.display_name)
		if nut.is_spent():
			_coconuts.erase(nut)
			nut.queue_free()


## Not at someone in a bubble, dying or talking, nor at a walk-assist player who has stopped
## to wait for a jump (one button leaves no way to step aside).
func _monkey_target(monkey: Monkey) -> PlayerController:
	var best: PlayerController = null
	for p in players:
		if p.is_bubbled() or p.is_dying() or p.frozen or not monkey.can_reach(p.global_position):
			continue
		if p.assists.walks() and absf(p.velocity.x) < 20.0:
			continue
		if best == null or monkey.global_position.distance_to(p.global_position) < monkey.global_position.distance_to(best.global_position):
			best = p
	return best


# --- Story: talking with Piggy ----------------------------------------------------------------

## Starts the talk when someone walks up to Piggy, and plays it from the players' input
## (each player's last frame: either player can answer).
func _update_story() -> void:
	if _piggy == null:
		return
	if _piggy.enabled != GameSettings.story:
		_piggy.set_enabled(GameSettings.story)
		if _talk and not GameSettings.story:
			_end_talk()
	if _talk:
		_talk.step(_player_frames())
		if _talk.is_over():
			_end_talk()
		else:
			_show_talk()
		return
	for p in players:
		if not p.is_bubbled() and p.is_on_floor() and _piggy.touching(p):
			_start_talk(p)
			return


func is_talking() -> bool:
	return _talk != null


func _player_frames() -> Array:
	var frames: Array = players.map(func(p: PlayerController) -> InputFrame: return p.last_frame)
	if _p2_idle_frame:
		frames.append(_p2_idle_frame)
	return frames


## Can player 2 join now? Early in the level (or with the touch 2P switch on), not while
## talking, not while recording (joins aren't recorded).
func can_join() -> bool:
	if recorder.is_active() or is_talking() or is_complete:
		return false
	var touch_two_player := _touch != null and _touch.shown and TouchControls.two_player
	return elapsed < JOIN_SECONDS or touch_two_player


func _start_talk(p: PlayerController) -> void:
	_talker = p
	_talk = Conversation.create(Dialogue.load_file(Piggy.DIALOGUE_PATH))
	_talk.begin(_player_frames())
	for other in players:
		other.frozen = true
	_camera.targets.append(_piggy)  # keep her in the shot
	_show_talk()


func _end_talk() -> void:
	if _talk.dialogue.outcome == Dialogue.PASS:
		_piggy.let_pass()
		_set_status("Piggy lets you by")
	_talk = null
	_talker = null
	for p in players:
		p.frozen = is_complete
	_camera.targets.erase(_piggy)
	_bubbles.hide_all()


func _show_talk() -> void:
	if not is_instance_valid(_talker):
		_talker = players[0]
	if _talk.dialogue.is_choice():
		_bubbles.show_choices(_talker.character.display_name, _talk.dialogue.options(), _talk.highlight,
				_talker, Vector2(0, -PlayerController.HITBOX.y), _talker.character.ear_color.darkened(0.35))
	else:
		_bubbles.show_line("Piggy", _talk.dialogue.text(), _piggy, Piggy.HEAD, Piggy.DARK_PINK)


func _toggle_story() -> void:
	GameSettings.story = not GameSettings.story
	GameSettings.save()
	_refresh_menu()


# --- Boss fights --------------------------------------------------------------------------

func _update_battle(dt: float) -> void:
	if battle == null:
		return
	battle.step(dt, players)
	var fighting := battle.anyone_fighting()
	# Keep the boss in the shot while anyone is fighting.
	if fighting and not _camera.targets.has(battle.boss):
		_camera.targets.append(battle.boss)
	elif not fighting:
		_camera.targets.erase(battle.boss)
	_frame_grand_door()


func _on_boss_beaten() -> void:
	_set_status(battle.boss.beaten_message)
	for exit in _exits:
		exit.reveal()


## Once the grand door is out, keep it in the shot while anyone is near it.
func _frame_grand_door() -> void:
	if not battle.boss.defeated:
		return
	for exit in _exits:
		if not exit.grand:
			continue
		var near := players.any(func(p: PlayerController) -> bool:
			return absf(p.global_position.x - exit.global_position.x) < battle.boss.arena_length + 64.0)
		if near and not _camera.targets.has(exit):
			_camera.targets.append(exit)
		elif not near:
			_camera.targets.erase(exit)


## A shortcut (B, V or G, or the menu's boss buttons): load the boss's level afresh, at the fight.
func go_to_boss(scene_path: String) -> void:
	if recorder.is_active():
		return
	start_at_boss = scene_path
	get_tree().change_scene_to_file(scene_path)


## Moves everyone to the last checkpoint before the boss.
func skip_to_boss() -> void:
	if battle == null:
		return
	var before: Checkpoint = null
	for cp in _checkpoints:
		if cp.global_position.x < battle.boss.global_position.x and (before == null or cp.global_position.x > before.global_position.x):
			before = cp
	if before == null:
		return
	_on_checkpoint_reached(before, null)
	for p in players:
		p.respawn()
	_camera.snap()


# --- Pull-along bubble --------------------------------------------------------------------

## When two players are too far apart to fit on screen at full zoom-out, the one further
## behind becomes a bubble and floats to the leader.
func _update_bubbles(dt: float) -> void:
	var active: Array[PlayerController] = []
	for p in players:
		if not p.is_bubbled() and not p.is_dying():
			active.append(p)
	if active.size() < 2:
		_behind_time.clear()
		return
	var limit := SharedCamera.max_spread(SharedCamera.base_viewport(), _camera.margin, _camera.min_zoom * _camera.zoom_scale)
	var a := active[0]
	var b := active[1]
	var gap := (a.global_position - b.global_position).abs()
	if gap.x <= limit.x and gap.y <= limit.y:
		_behind_time.clear()
		return
	var trailing := Level.trailing_player(a, b)
	var leader := b if trailing == a else a
	_behind_time[trailing] = _behind_time.get(trailing, 0.0) + dt
	if _behind_time[trailing] >= BUBBLE_DELAY:
		var away := (trailing.global_position - leader.global_position).limit_length(BUBBLE_START_DISTANCE)
		trailing.global_position = leader.global_position + away
		trailing.reset_physics_interpolation()
		trailing.enter_bubble(leader)
		_behind_time.erase(trailing)


## Where jump goes after finishing a level: the next level, back to Level 1 after the last,
## or the same scene for rooms that aren't in the level list.
static func after_completing(scene_path: String) -> String:
	var i := LEVELS.find(scene_path)
	if i < 0:
		return scene_path
	return LEVELS[(i + 1) % LEVELS.size()]


## Levels run left to right: the player with the smaller x is behind.
## On a tie, the lower one (larger y) is behind.
static func trailing_player(a: Node2D, b: Node2D) -> Node2D:
	if not is_equal_approx(a.global_position.x, b.global_position.x):
		return a if a.global_position.x < b.global_position.x else b
	return a if a.global_position.y > b.global_position.y else b


# --- HUD and keys -----------------------------------------------------------------------------

func _process(_dt: float) -> void:
	var lines := PackedStringArray()
	var touch_mode := _touch != null and _touch.shown
	if touch_mode:
		lines.append(level_name)
	elif OS.has_feature("web"):
		# Browser build: tuning and recording can't save there, so only show the play keys.
		lines.append("%s   Esc menu   1/2 easy mode   R reset   L next level   B/V/G bosses   N music" % level_name)
	else:
		lines.append("%s   Esc menu   F1 tuning   T trails   1/2 easy   R reset   -/= text   C record   L next   B/V/G bosses   N music" % level_name)
	if players.size() < 2 and _p2_source and can_join():
		if touch_mode:
			if TouchControls.two_player:
				lines.append("Baby Bear: press your jump button to join")
		else:
			lines.append("Player 2: press Up or gamepad 2 jump to join as Baby Bear")
	if not touch_mode and ((battle and battle.anyone_fighting()) or _throws.anyone_in_range(players)):
		lines.append("Hold F to throw carrots (Baby Bear throws honey with /, gamepad: X)")
	for p in players:
		var line := p.character.display_name
		if debug_readout:
			line += "  speed %4.0f, %4.0f  %s" % [p.velocity.x, p.velocity.y, "floor" if p.is_on_floor() else "air"]
		line += ("  EASY" + ("+WALK" if p.assists.auto_walk else "") if p.assists.enabled else "") + ("  (bubble)" if p.is_bubbled() else "")
		if p.power_time_left > 0.0:
			line += "  CARROT %.1f s" % p.power_time_left
		lines.append(line)
	var waiting := _waiting_at_exit()
	if waiting != "":
		lines.append(waiting)
	if recorder.is_active():
		lines.append("[REC] %.1f s   press C to stop and save" % recorder.elapsed())
	elif Time.get_ticks_msec() / 1000.0 < _status_until:
		lines.append(_status)
	_hud.text = "\n".join(lines)


func _waiting_at_exit() -> String:
	if is_complete or players.size() < 2:
		return ""
	for exit in _exits:
		var inside: Array[String] = []
		var outside: Array[String] = []
		for p in players:
			if exit.contains(p):
				inside.append(p.character.display_name)
			else:
				outside.append(p.character.display_name)
		if not inside.is_empty() and not outside.is_empty():
			return "%s is at the door, waiting for %s" % [", ".join(inside), ", ".join(outside)]
	return ""


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F1:
			_panel.toggle()
		KEY_T:
			_toggle_trails()
		KEY_1:
			_toggle_easy(0)
		KEY_2:
			_toggle_easy(1)
		KEY_C:
			if is_talking():
				return
			if recorder.is_active():
				_stop_recording()
			elif not is_complete:
				recorder.start(players, scene_file_path)
		KEY_L:
			_next_scene()
		KEY_B:
			go_to_boss(DRAGON_LEVEL)
		KEY_V:
			go_to_boss(SNOWMAN_LEVEL)
		KEY_G:
			go_to_boss(GORILLA_LEVEL)
		KEY_M:
			if _touch:
				_touch.toggle_forced()
		KEY_N:
			_toggle_music()
		KEY_MINUS:
			UnscaledLayer.adjust(get_tree(), 1.0 / 1.15)
		KEY_EQUAL:
			UnscaledLayer.adjust(get_tree(), 1.15)
		KEY_R:
			if is_complete:
				get_tree().reload_current_scene()
				return
			if recorder.is_active() or is_talking():
				return  # a reset mid-recording isn't captured; mid-talk, finish talking first
			for p in players:
				p.respawn()
			_camera.snap()


## Menu's Jump trail switch (or T). Saved on the device.
func _toggle_trails() -> void:
	GameSettings.trails = not GameSettings.trails
	for p in players:
		p.show_trail = GameSettings.trails
	GameSettings.save()
	_refresh_menu()


func _toggle_music() -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.toggle()
	if _touch:
		_touch.update_music_button()
	_refresh_menu()


func _apply_touch_zoom() -> void:
	_camera.zoom_scale = TOUCH_ZOOM if _touch.shown else 1.0
	_camera.snap()


func _next_scene() -> void:
	if recorder.is_active():
		return
	var i := SCENES.find(scene_file_path)
	get_tree().change_scene_to_file(SCENES[(i + 1) % SCENES.size()])


## Touch 1P/2P button: switching back to one player sends Baby Bear home.
func _on_touch_two_player_changed(enabled: bool) -> void:
	if not enabled and players.size() > 1 and not recorder.is_active():
		remove_player(players[1])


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
	_status_until = Time.get_ticks_msec() / 1000.0 + 4.0


## Steps a player through normal -> easy -> easy + walk. Saved on the device, so it survives
## restarts, the next level and the next visit, and applies to Baby Bear when he joins later.
func _toggle_easy(index: int) -> void:
	if recorder.is_active():
		return  # easy mode isn't recorded mid-run
	GameSettings.easy_modes[index] = Assists.next_mode(GameSettings.easy_modes[index])
	if index < players.size():
		players[index].assists.set_mode(GameSettings.easy_modes[index])
	GameSettings.save()
	if _touch:
		_touch.show_easy_modes(GameSettings.easy_modes)
	_refresh_menu()


## Menu's carrot − / +: how long carrot power lasts from the next carrot on.
func _set_carrot_seconds(seconds: int) -> void:
	GameSettings.carrot_seconds = seconds
	GameSettings.save()
	_refresh_menu()


func _refresh_menu() -> void:
	if _menu == null:
		return
	var music := get_node_or_null("/root/Music")
	var tuning := load(Carrot.TUNING_PATH) as CarrotPowerTuning
	_menu.refresh(GameSettings.easy_modes, music == null or music.enabled, tuning.duration)

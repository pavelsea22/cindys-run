class_name Autopilot
extends InputSource
## Test helper: a very simple player that runs right and does a full jump whenever there is
## a wall, a gap or a snake just ahead. If it can finish a level, the level's main route is beatable
## with the current tuning. (A crude, cheap stand-in for the shelved beatability bot.)

const JUMP_TICKS := 26

var player: PlayerController
var ground: TileMapLayer
var _hold := 0
var _was_held := false
var _talk_ticks := 0


static func create(p_ground: TileMapLayer) -> Autopilot:
	var a := Autopilot.new()
	a.ground = p_ground
	return a


func next_frame() -> InputFrame:
	if player and player.frozen:
		# In a conversation: keep running right (doesn't count once held) and tap jump now
		# and then, which picks the first answer each time.
		_talk_ticks += 1
		var tap := _talk_ticks % 20 == 0
		_was_held = tap
		return InputFrame.make(1.0, tap, tap)
	if player and player.is_on_floor():
		var feet := player.global_position + Vector2(0, PlayerController.HITBOX.y / 2.0)
		# Jump at the last moment, like a good player: when the ground just past the front of
		# the body ends.
		var gap_ahead := not _solid(feet + Vector2(PlayerController.HITBOX.x / 2.0 + 2, 8))
		var wall_ahead := _solid(player.global_position + Vector2(30, 0))
		var snake_ahead := player.get_tree().get_nodes_in_group(Snake.GROUP).any(
				func(s: Snake) -> bool: return s.is_ahead(player.global_position, 1, 24.0))
		if gap_ahead or wall_ahead or snake_ahead:
			_hold = JUMP_TICKS
	var held := _hold > 0
	if _hold > 0:
		_hold -= 1
	var pressed := held and not _was_held
	_was_held = held
	# Always throwing: it only does anything in the dragon fight.
	return InputFrame.make(1.0, pressed, held, 0.0, true)


func _solid(world: Vector2) -> bool:
	return ground.get_cell_source_id(ground.local_to_map(ground.to_local(world))) != -1

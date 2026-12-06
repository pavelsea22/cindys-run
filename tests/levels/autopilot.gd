class_name Autopilot
extends InputSource
## Test helper: a very simple player that runs right and does a full jump whenever there is
## a wall or a gap just ahead. If it can finish a level, the level's main route is beatable
## with the current tuning. (A crude, cheap stand-in for the shelved beatability bot.)

const JUMP_TICKS := 26

var player: PlayerController
var ground: TileMapLayer
var _hold := 0
var _was_held := false


static func create(p_ground: TileMapLayer) -> Autopilot:
	var a := Autopilot.new()
	a.ground = p_ground
	return a


func next_frame() -> InputFrame:
	if player and player.is_on_floor():
		var feet := player.global_position + Vector2(0, PlayerController.HITBOX.y / 2.0)
		# Jump at the last moment, like a good player: when the ground just past the front of
		# the body ends.
		var gap_ahead := not _solid(feet + Vector2(PlayerController.HITBOX.x / 2.0 + 2, 8))
		var wall_ahead := _solid(player.global_position + Vector2(30, 0))
		if gap_ahead or wall_ahead:
			_hold = JUMP_TICKS
	var held := _hold > 0
	if _hold > 0:
		_hold -= 1
	var pressed := held and not _was_held
	_was_held = held
	return InputFrame.make(1.0, pressed, held)


func _solid(world: Vector2) -> bool:
	return ground.get_cell_source_id(ground.local_to_map(ground.to_local(world))) != -1

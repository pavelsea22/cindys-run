@tool
class_name LevelExit
extends Area2D
## The door at the end of a level. The level completes when every player is inside it.
## Place it with its origin on the floor (bottom-center of the door).

const GROUP := "exits"


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	collision_layer = 0
	collision_mask = PlayerController.PLAYER_LAYER
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 60)
	shape.shape = rect
	shape.position = Vector2(0, -30)
	add_child(shape)
	add_child(KenneyTiles.sprite(KenneyTiles.DOOR_BOTTOM, Vector2.ZERO))
	add_child(KenneyTiles.sprite(KenneyTiles.DOOR_TOP, Vector2(0, -32)))


func contains(player: PlayerController) -> bool:
	return overlaps_body(player)

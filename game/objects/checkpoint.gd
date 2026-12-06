@tool
class_name Checkpoint
extends Area2D
## A flag. When a player touches it, it becomes the shared respawn point for everyone.
## Place it with its origin on the floor (bottom-center of the flag pole).

signal reached(checkpoint: Checkpoint, player: PlayerController)

const GROUP := "checkpoints"
const INACTIVE := Color(0.55, 0.55, 0.6)

var active := false
var _flag: Sprite2D
var _pole: Sprite2D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	collision_layer = 0
	collision_mask = PlayerController.PLAYER_LAYER
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 64)
	shape.shape = rect
	shape.position = Vector2(0, -32)
	add_child(shape)

	_pole = KenneyTiles.sprite(KenneyTiles.POLE, Vector2.ZERO)
	_flag = KenneyTiles.sprite(KenneyTiles.FLAG, Vector2(0, -32))
	add_child(_pole)
	add_child(_flag)
	set_active(false)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


## Where players respawn: standing on the floor at the flag.
func respawn_position() -> Vector2:
	return global_position + Vector2(0, -PlayerController.HITBOX.y / 2.0)


func set_active(value: bool) -> void:
	active = value
	var tint := Color.WHITE if value else INACTIVE
	_flag.modulate = tint
	_pole.modulate = tint
	if value and is_inside_tree() and not Engine.is_editor_hint():
		var tween := create_tween()
		_flag.scale = Vector2.ONE * KenneyTiles.WORLD_SCALE * 1.4
		tween.tween_property(_flag, "scale", Vector2.ONE * KenneyTiles.WORLD_SCALE, 0.25)


func _on_body_entered(body: Node2D) -> void:
	var player := body as PlayerController
	if player and not player.is_bubbled():
		reached.emit(self, player)

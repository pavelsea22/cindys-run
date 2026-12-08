@tool
class_name Carrot
extends Area2D
## A carrot growing out of the ground. Whoever touches it gets carrot power;
## it grows back after a while so the other player can have one too.
## Place it with its origin on the floor.
##
## Art: assets/objects/carrot.png (16 x 32 game units, bottom centre at origin).

signal eaten(carrot: Carrot, player: PlayerController)

const TUNING_PATH := "res://game/tuning/carrot_power.tres"
const SPRITE_PATH := "res://assets/objects/carrot.png"
## Display size in game units.
const SPRITE_SIZE := Vector2(16.0, 32.0)

var tuning: CarrotPowerTuning
var available := true
var _regrow_left := 0.0
var _sprite: Texture2D


func _ready() -> void:
	_sprite = load(SPRITE_PATH) as Texture2D
	if not Engine.is_editor_hint():
		tuning = load(TUNING_PATH)
	collision_layer = 0
	collision_mask = PlayerController.PLAYER_LAYER
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 30)
	shape.shape = rect
	shape.position = Vector2(0, -15)
	add_child(shape)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _physics_process(dt: float) -> void:
	if Engine.is_editor_hint() or available:
		return
	_regrow_left -= dt
	if _regrow_left <= 0.0:
		available = true
		queue_redraw()
		# Someone may be standing on it as it grows back.
		for body in get_overlapping_bodies():
			if _try_eat(body):
				break


func _draw() -> void:
	if not available:
		# A small green sprout while it grows back.
		draw_line(Vector2(0, 0), Vector2(0, -6), Color(0.3, 0.7, 0.3), 2.0)
		return
	if _sprite != null:
		draw_texture_rect(_sprite,
				Rect2(-SPRITE_SIZE.x / 2.0, -SPRITE_SIZE.y, SPRITE_SIZE.x, SPRITE_SIZE.y),
				false)
	else:
		# Fallback code drawing.
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -22), Vector2(6, -22), Vector2(0, 0)]), Color(1.0, 0.55, 0.1))
		draw_polyline(PackedVector2Array([Vector2(-6, -22), Vector2(6, -22), Vector2(0, 0), Vector2(-6, -22)]), Color(0.55, 0.25, 0.05), 1.5)
		for x in [-4.0, 0.0, 4.0]:
			draw_line(Vector2(x * 0.5, -22), Vector2(x, -30), Color(0.25, 0.65, 0.25), 2.5)


func _on_body_entered(body: Node2D) -> void:
	_try_eat(body)


func _try_eat(body: Node2D) -> bool:
	var player := body as PlayerController
	if not available or player == null or player.is_bubbled():
		return false
	player.give_carrot_power(tuning)
	available = false
	_regrow_left = tuning.regrow_time
	queue_redraw()
	eaten.emit(self, player)
	return true

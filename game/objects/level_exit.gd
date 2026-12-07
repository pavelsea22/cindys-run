@tool
class_name LevelExit
extends Area2D
## The door at the end of a level. The level completes when every player is inside it.
## Place it with its origin on the floor (bottom-center of the door).
##
## A `grand` door is the big one behind a dragon: not there at all until reveal(), then it
## appears, its doors swing open, and only then can players go in.
## Art: assets/objects/grand_door.png, drawn by tools/make_door.py.

const GROUP := "exits"
const GRAND_SHEET := "res://assets/objects/grand_door.png"
const GRAND_CELL := Vector2(72, 92)
const GRAND_SCALE := 2.0
const GRAND_FRAMES := 5
## Seconds to appear (closed), then to swing open.
const APPEAR_SECONDS := 0.6
const OPEN_SECONDS := 0.9

@export var grand := false

## Seconds since reveal() was called (below zero: not yet).
var _revealed_for := -1.0
var _sheet: Texture2D
var _time := 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	collision_layer = 0
	collision_mask = PlayerController.PLAYER_LAYER
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(80, 120) if grand else Vector2(28, 60)
	shape.shape = rect
	shape.position = Vector2(0, -rect.size.y / 2.0)
	add_child(shape)
	if not grand:
		add_child(KenneyTiles.sprite(KenneyTiles.DOOR_BOTTOM, Vector2.ZERO))
		add_child(KenneyTiles.sprite(KenneyTiles.DOOR_TOP, Vector2(0, -32)))
		return
	z_index = -1  # behind the dragon and the players
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet = load(GRAND_SHEET) as Texture2D
	visible = Engine.is_editor_hint()


## The dragon is beaten: bring the grand door out.
func reveal() -> void:
	if not grand or _revealed_for >= 0.0:
		return
	_revealed_for = 0.0
	visible = true
	modulate.a = 0.0


func is_open() -> bool:
	return not grand or _revealed_for >= APPEAR_SECONDS + OPEN_SECONDS


func contains(player: PlayerController) -> bool:
	return is_open() and overlaps_body(player)


func _physics_process(dt: float) -> void:
	if Engine.is_editor_hint() or not grand or _revealed_for < 0.0:
		return
	_revealed_for += dt
	_time += dt
	modulate.a = clampf(_revealed_for / APPEAR_SECONDS, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if not grand:
		return
	var open := clampf((_revealed_for - APPEAR_SECONDS) / OPEN_SECONDS, 0.0, 1.0)
	var frame := int(open * (GRAND_FRAMES - 1))
	var size := GRAND_CELL * GRAND_SCALE
	# A soft glow once the light is coming out.
	for i in 3:
		draw_circle(Vector2(0, -70), 80.0 + i * 16.0, Color(1.0, 0.92, 0.55, 0.12 * open))
	draw_texture_rect_region(_sheet, Rect2(Vector2(-size.x / 2.0, -size.y), size),
			Rect2(Vector2(frame * GRAND_CELL.x, 0), GRAND_CELL))
	# Twinkles around the arch.
	for i in 7:
		var a := PI + PI * (i + 0.5) / 7.0
		var at := Vector2(cos(a), sin(a)) * (82.0 + (i % 2) * 14.0) + Vector2(0, -108)
		var r := 6.0 * maxf(sin(_time * 4.0 + i * 1.9), 0.0)
		draw_line(at - Vector2(r, 0), at + Vector2(r, 0), Color(1.0, 0.85, 0.25), 2.0)
		draw_line(at - Vector2(0, r), at + Vector2(0, r), Color(1.0, 0.85, 0.25), 2.0)

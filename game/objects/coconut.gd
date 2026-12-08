class_name Coconut
extends BossShot
## A coconut, thrown by a monkey or the gorilla. Normally lobbed at where a player is standing:
## step out from under it. The gorilla also rolls them in low, to be jumped over. Either way it
## cracks open. In a boss fight, a thrown carrot or honey pot breaks it in mid-air.

const NUT_PATH := "res://assets/characters/coconut.png"
const SPLAT_PATH := "res://assets/characters/coconut_splat.png"
const SPLAT_CELL := Vector2(140, 110)
const SPLAT_FRAMES := 4
const SPLAT_SECONDS := 0.5
const SPLAT_SCALE := 0.3
const SIZE := 20.0
## What hurts (smaller than the picture, to be forgiving).
const HIT_SIZE := Vector2(16, 16)
const GRAVITY := 500.0
## A carrot this close breaks it (generous).
const BREAK_DISTANCE := 20.0
## A low one's height above the floor, and how fast it gets down to it.
const ROLL_HEIGHT := 12.0
const DROP_SPEED := 180.0

var velocity := Vector2.ZERO
## World y of the floor, where it cracks.
var floor_y := 0.0
var low := false
var _splatting := -1.0
var _nut: Texture2D
var _splat: Texture2D


## Reaches `to` after `seconds`.
static func lob(from: Vector2, to: Vector2, seconds: float, p_floor_y: float) -> Coconut:
	var c := Coconut.new()
	c.position = from
	c.floor_y = p_floor_y
	c.velocity = (to - from) / seconds - Vector2(0, GRAVITY) * seconds / 2.0
	return c


static func roll(from: Vector2, speed: float, p_floor_y: float) -> Coconut:
	var c := Coconut.new()
	c.position = from
	c.floor_y = p_floor_y
	c.velocity = Vector2(-speed, 0)
	c.low = true
	return c


func _ready() -> void:
	_nut = load(NUT_PATH) as Texture2D
	_splat = load(SPLAT_PATH) as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func is_splatting() -> bool:
	return _splatting >= 0.0


func step(dt: float) -> void:
	queue_redraw()
	if is_splatting():
		_splatting += dt
		return
	if low:
		position.x += velocity.x * dt
		position.y = move_toward(position.y, floor_y - ROLL_HEIGHT, DROP_SPEED * dt)
		rotation -= 10.0 * dt
		return
	position += velocity * dt + Vector2(0, GRAVITY) * dt * dt / 2.0
	velocity.y += GRAVITY * dt
	rotation += 6.0 * dt * signf(velocity.x)
	if velocity.y > 0.0 and position.y >= floor_y - SIZE / 2.0:
		position.y = floor_y - SIZE / 2.0
		burst()


func hits(player_center: Vector2) -> bool:
	return not is_splatting() and _overlaps(HIT_SIZE, player_center)


func broken_by(thrown_at: Vector2) -> bool:
	return not is_splatting() and position.distance_to(thrown_at) < BREAK_DISTANCE


func burst() -> bool:
	if not is_splatting():
		_splatting = 0.0
		rotation = 0.0
	return false  # stays for the splat


func is_spent() -> bool:
	return _splatting >= SPLAT_SECONDS


func _draw() -> void:
	if _nut == null:
		return
	if not is_splatting():
		draw_texture_rect(_nut, Rect2(Vector2(-SIZE, -SIZE) / 2.0, Vector2(SIZE, SIZE)), false)
		return
	var frame := mini(int(_splatting / SPLAT_SECONDS * SPLAT_FRAMES), SPLAT_FRAMES - 1)
	var size := SPLAT_CELL * SPLAT_SCALE
	draw_texture_rect_region(_splat, Rect2(Vector2(-size.x / 2.0, SIZE / 2.0 - size.y), size),
			Rect2(Vector2(frame * SPLAT_CELL.x, 0), SPLAT_CELL))

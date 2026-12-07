class_name Snowball
extends BossShot
## The snowman's throw. Normally a lob aimed where the player is standing: step out from under
## it. For the one-button walk assist it comes in low and level instead, to be jumped over.
## Either way it ends in a splash. A thrown carrot breaks it in mid-air.

const BALL_PATH := "res://assets/characters/snowball.png"
const SPLASH_PATH := "res://assets/characters/snow_splash.png"
const SPLASH_CELL := Vector2(180, 110)
const SPLASH_FRAMES := 5
const SPLASH_SECONDS := 0.4
const SPLASH_SCALE := 0.4
## Drawn size of the ball, and what hurts (smaller, to be forgiving).
const SIZE := 22.0
const HIT_SIZE := Vector2(18, 16)
## A carrot this close breaks it (generous).
const BREAK_DISTANCE := 18.0
const GRAVITY := 500.0
## A low ball's height above the floor, and how fast it gets down to it.
const ROLL_HEIGHT := 12.0
const DROP_SPEED := 160.0

var velocity := Vector2.ZERO
## World y of the floor, where it splashes.
var floor_y := 0.0
var low := false

var _splashing := -1.0
var _ball: Texture2D
var _splash: Texture2D


## A lob that reaches `to` after `seconds`.
static func lob(from: Vector2, to: Vector2, seconds: float, p_floor_y: float) -> Snowball:
	var s := Snowball.new()
	s.position = from
	s.floor_y = p_floor_y
	s.velocity = (to - from) / seconds - Vector2(0, GRAVITY) * seconds / 2.0
	return s


static func skim(from: Vector2, speed: float, p_floor_y: float) -> Snowball:
	var s := Snowball.new()
	s.position = from
	s.floor_y = p_floor_y
	s.velocity = Vector2(-speed, 0)
	s.low = true
	return s


func _ready() -> void:
	_ball = load(BALL_PATH) as Texture2D
	_splash = load(SPLASH_PATH) as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func is_splashing() -> bool:
	return _splashing >= 0.0


func step(dt: float) -> void:
	queue_redraw()
	if is_splashing():
		_splashing += dt
		return
	if low:
		position.x += velocity.x * dt
		position.y = move_toward(position.y, floor_y - ROLL_HEIGHT, DROP_SPEED * dt)
		return
	position += velocity * dt + Vector2(0, GRAVITY) * dt * dt / 2.0
	velocity.y += GRAVITY * dt
	if velocity.y > 0.0 and position.y >= floor_y - SIZE / 2.0:
		position.y = floor_y - SIZE / 2.0
		burst()


func hits(player_center: Vector2) -> bool:
	return not is_splashing() and _overlaps(HIT_SIZE, player_center)


func broken_by(carrot_at: Vector2) -> bool:
	return not is_splashing() and position.distance_to(carrot_at) < BREAK_DISTANCE


func burst() -> bool:
	if not is_splashing():
		_splashing = 0.0
	return false  # stays for the splash


func is_spent() -> bool:
	return _splashing >= SPLASH_SECONDS


func _draw() -> void:
	if _ball == null:
		return
	if not is_splashing():
		draw_texture_rect(_ball, Rect2(Vector2(-SIZE, -SIZE) / 2.0, Vector2(SIZE, SIZE)), false)
		return
	var frame := mini(int(_splashing / SPLASH_SECONDS * SPLASH_FRAMES), SPLASH_FRAMES - 1)
	var size := SPLASH_CELL * SPLASH_SCALE
	draw_texture_rect_region(_splash, Rect2(Vector2(-size.x / 2.0, SIZE / 2.0 - size.y), size),
			Rect2(Vector2(frame * SPLASH_CELL.x, 0), SPLASH_CELL))

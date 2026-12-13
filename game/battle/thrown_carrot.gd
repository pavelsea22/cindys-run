class_name ThrownCarrot
extends Node2D
## A carrot lobbed at a boss, snake or monkey (Baby Bear's is a pot of `honey`; it behaves the same). It always arrives (aiming is not the skill here; dodging
## is), so it is an arc from the thrower to the target, bending to follow if the target moves.
## Thrown with her back to the boss it is `loose`: it flies the way she faces and misses him.
## Moved by BossBattle or EnemyThrows.
##
## Art: assets/objects/thrown_carrot.png (24 × 12 game units, centred).

const SPRITE_PATH := "res://assets/objects/thrown_carrot.png"
const HONEY_SPRITE_PATH := "res://assets/objects/honey_pot.png"
## Display sizes in game units.
const SPRITE_SIZE := Vector2(24.0, 12.0)
const HONEY_SPRITE_SIZE := Vector2(18.0, 18.0)

const GRAVITY := 900.0
## Roughly how fast it travels across, and the shortest and longest it may take.
const SPEED := 420.0
const MIN_FLIGHT := 0.35
const MAX_FLIGHT := 0.8
const SPIN := 14.0
## A loose carrot: how it leaves the hand (x is toward the facing side) and how long it lasts.
const LOOSE_VELOCITY := Vector2(420, -180)
const LOOSE_FLIGHT := 0.55

var velocity := Vector2.ZERO
var flight_left := 0.0
var loose := false
var honey := false
var _sprite: Texture2D
var _honey_sprite: Texture2D


func _ready() -> void:
	_sprite = load(SPRITE_PATH) as Texture2D
	_honey_sprite = load(HONEY_SPRITE_PATH) as Texture2D


## `seconds`: how long to take; 0 = by distance (flight_time).
static func create(from: Vector2, to: Vector2, seconds: float = 0.0) -> ThrownCarrot:
	var c := ThrownCarrot.new()
	c.position = from
	c.target = to
	c.flight_left = seconds if seconds > 0.0 else flight_time(from, to)
	c.velocity = launch_velocity(from, to, c.flight_left)
	return c


## `direction`: 1 = to the right, -1 = to the left.
static func create_loose(from: Vector2, direction: int) -> ThrownCarrot:
	var c := ThrownCarrot.new()
	c.loose = true
	c.position = from
	c.flight_left = LOOSE_FLIGHT
	c.velocity = Vector2(LOOSE_VELOCITY.x * direction, LOOSE_VELOCITY.y)
	return c


static func flight_time(from: Vector2, to: Vector2) -> float:
	return clampf(from.distance_to(to) / SPEED, MIN_FLIGHT, MAX_FLIGHT)


## The velocity that goes from `from` to `to` in `time` seconds under GRAVITY. Pure.
static func launch_velocity(from: Vector2, to: Vector2, time: float) -> Vector2:
	return (to - from) / time - Vector2(0, GRAVITY) * time / 2.0


## Where it is heading.
var target := Vector2.ZERO


## Returns true when it has arrived. `to`: where the target is now.
func step(dt: float, to: Vector2 = target) -> bool:
	if not loose and to != target and flight_left > 0.0:
		target = to
		velocity = launch_velocity(position, target, flight_left)
	var t := minf(dt, flight_left)
	position += velocity * t + Vector2(0, GRAVITY) * t * t / 2.0
	velocity.y += GRAVITY * t
	flight_left -= t
	rotation += SPIN * t * (-1.0 if velocity.x < 0.0 else 1.0)
	return flight_left <= 1e-4


## A pot of honey, centered on `at`, about 18 * `scale` pixels across.
static func draw_honey(canvas: CanvasItem, at: Vector2, scale: float = 1.0) -> void:
	var line := Color(0.4, 0.2, 0.08)
	var belly := PackedVector2Array()
	for p: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(8, -1), Vector2(8, 4), Vector2(5, 9),
			Vector2(-5, 9), Vector2(-8, 4), Vector2(-8, -1)]:
		belly.append(at + p * scale)
	canvas.draw_colored_polygon(belly, Color(0.78, 0.45, 0.2))
	belly.append(belly[0])
	canvas.draw_polyline(belly, line, 1.2 * scale)
	# The rim, with honey spilling over it.
	var gold := Color(1.0, 0.8, 0.15)
	canvas.draw_rect(Rect2(at + Vector2(-6, -9) * scale, Vector2(12, 4) * scale), gold)
	canvas.draw_rect(Rect2(at + Vector2(-6, -9) * scale, Vector2(12, 4) * scale), line, false, 1.2 * scale)
	for drip: Vector2 in [Vector2(-3, -3), Vector2(3, -1)]:
		canvas.draw_line(at + Vector2(drip.x, -5) * scale, at + drip * scale, gold, 2.6 * scale)
		canvas.draw_circle(at + drip * scale, 1.5 * scale, gold)


func _draw() -> void:
	if honey:
		if _honey_sprite != null:
			draw_texture_rect(_honey_sprite,
					Rect2(-HONEY_SPRITE_SIZE.x / 2.0, -HONEY_SPRITE_SIZE.y / 2.0,
					HONEY_SPRITE_SIZE.x, HONEY_SPRITE_SIZE.y), false)
		else:
			draw_honey(self, Vector2.ZERO)
		return
	if _sprite != null:
		draw_texture_rect(_sprite,
				Rect2(-SPRITE_SIZE.x / 2.0, -SPRITE_SIZE.y / 2.0, SPRITE_SIZE.x, SPRITE_SIZE.y),
				false)
	else:
		# Fallback code drawing.
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -4), Vector2(-8, 4), Vector2(9, 0)]), Color(1.0, 0.55, 0.1))
		draw_polyline(PackedVector2Array([Vector2(-8, -4), Vector2(9, 0), Vector2(-8, 4), Vector2(-8, -4)]), Color(0.55, 0.25, 0.05), 1.2)
		for y in [-3.0, 0.0, 3.0]:
			draw_line(Vector2(-8, y * 0.5), Vector2(-14, y * 1.5), Color(0.25, 0.65, 0.25), 2.0)

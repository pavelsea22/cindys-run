@tool
class_name Snake
extends Node2D
## A snake coiled on the ground. Touch it and it bites: the player floats up as an angel
## and respawns at the checkpoint. Land on it from above and it is killed instead (stars, then
## gone for the rest of the level). A thrown carrot or honey pot
## kills it too. It turns to face whoever is nearest and hisses when they are close.
## The walk assist stops in front of one, as at a pit. Place with origin on the floor.
##
## Art: assets/characters/snake.png, made by tools/make_snake.py.

const GROUP := "snakes"
const SPRITE_PATH := "res://assets/characters/snake.png"
const CELL := Vector2(350, 200)
## Middle of the coil in a cell.
const COIL := Vector2(105, 200)
const SPRITE_SCALE := 0.21
enum Row { IDLE, ATTACK, STUNNED }
## What bites: smaller than the picture, to be forgiving.
const BITE_SIZE := Vector2(20, 12)
const HISS_DISTANCE := 90.0
const STRIKE_SECONDS := 0.6
## Landing anywhere in here kills it: wider and taller than the bite, to be forgiving.
const STOMP_SIZE := Vector2(38, 22)
## How long it lies there seeing stars, the last part fading out.
const DEATH_SECONDS := 1.2
const FADE_SECONDS := 0.4

## -1 = facing left, 1 = facing right.
var facing := -1
var dead := false
var _dead_for := 0.0
var _sprite: Texture2D
var _time := 0.0
var _strike := 0.0
var _hissing := false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite = load(SPRITE_PATH) as Texture2D
	_time = fmod(position.x * 0.013, 1.0)  # so they don't all flick their tongues together


func bite_rect() -> Rect2:
	return Rect2(global_position + Vector2(-BITE_SIZE.x / 2.0, -BITE_SIZE.y), BITE_SIZE)


## Would a player centered here, moving at `velocity`, be landing on it?
func stomped_by(player_center: Vector2, velocity: Vector2, on_floor: bool) -> bool:
	if dead or on_floor or velocity.y <= 0.0:
		return false
	var top := Rect2(global_position + Vector2(-STOMP_SIZE.x / 2.0, -STOMP_SIZE.y), STOMP_SIZE)
	return top.intersects(Rect2(player_center - PlayerController.HITBOX / 2.0, PlayerController.HITBOX))


## Where throws are aimed.
func aim_point() -> Vector2:
	return global_position + Vector2(0, -10)


## What a thrown carrot has to touch.
func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-STOMP_SIZE.x / 2.0, -STOMP_SIZE.y), STOMP_SIZE)


func kill() -> void:
	dead = true
	_dead_for = 0.0
	_strike = 0.0


## Is a player centered here touching it?
func bites(player_center: Vector2) -> bool:
	return not dead and bite_rect().intersects(Rect2(player_center - PlayerController.HITBOX / 2.0, PlayerController.HITBOX))


## Is it just ahead of a player centered here, walking in `direction`, within `reach` of their front?
func is_ahead(player_center: Vector2, direction: int, reach: float) -> bool:
	var front := player_center.x + direction * PlayerController.HITBOX.x / 2.0
	var near := bite_rect().position.x if direction > 0 else bite_rect().end.x
	var gap := (near - front) * direction
	var level_with := absf(player_center.y + PlayerController.HITBOX.y / 2.0 - global_position.y) < 8.0
	return not dead and level_with and gap >= 0.0 and gap <= reach


## Plays the lunge (it just bit someone).
func strike() -> void:
	_strike = STRIKE_SECONDS


## One physics tick: look at whoever is nearest.
func step(dt: float, players: Array[PlayerController]) -> void:
	_time += dt
	_strike = maxf(_strike - dt, 0.0)
	if dead:
		_dead_for += dt
		modulate.a = clampf((DEATH_SECONDS - _dead_for) / FADE_SECONDS, 0.0, 1.0)
		visible = _dead_for < DEATH_SECONDS
		queue_redraw()
		return
	var nearest := INF
	for p in players:
		var to := p.global_position - global_position
		if to.length() < nearest:
			nearest = to.length()
			if _strike == 0.0:
				facing = 1 if to.x > 0.0 else -1
	_hissing = nearest < HISS_DISTANCE
	queue_redraw()


## Which frame of the sheet to show: (column, Row).
func frame() -> Vector2i:
	if dead:
		return Vector2i(int(_dead_for * 8.0) % 4, Row.STUNNED)
	if _strike > 0.0:
		return Vector2i(3 + mini(int((1.0 - _strike / STRIKE_SECONDS) * 4.0), 3), Row.ATTACK)
	if _hissing:
		return Vector2i(1 + int(_time * 6.0) % 2, Row.ATTACK)
	return Vector2i(int(_time / 0.35) % 4, Row.IDLE)


func _draw() -> void:
	if _sprite == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))  # the sheet faces right
	draw_texture_rect_region(_sprite, Rect2(-COIL * SPRITE_SCALE, CELL * SPRITE_SCALE),
			Rect2(Vector2(frame()) * CELL, CELL))
	draw_set_transform(Vector2.ZERO)

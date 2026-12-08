class_name TouchState
extends RefCounted
## Pure touch-control logic: where the on-screen buttons are, and which button each finger
## is holding. No scene tree, so it is unit-tested; TouchControls draws it and feeds it events.
##
## One player: ◀ ▶ bottom-left, a big jump button bottom-right, and any touch on the right
## side of the screen also jumps (easy for small hands).
## Two players: each player gets ◀ ▶ and jump on their own edge (player 1 left, player 2 right).

enum Kind { LEFT, RIGHT, JUMP, THROW }


class TouchButton:
	extends RefCounted
	var player: int
	var kind: Kind
	var center: Vector2
	var radius: float


## How far outside the drawn circle a touch still counts, as a multiple of the radius.
const HIT_SLOP := 1.5
## In one-player mode, touches right of this fraction of the width (and below the top bar) jump.
const JUMP_ZONE_X := 0.55
const TOP_BAR_Y := 0.2

var two_player := false
## The throw buttons are only there in a boss fight or near a snake or monkey (set_throw).
var throw_shown := false
var view_size := Vector2(960, 540)
var buttons: Array[TouchButton] = []
var _fingers: Dictionary = {}  # finger index -> TouchButton (or null: touching nothing)


## Recomputes button positions for a screen size (in canvas units) and player count.
## Lifts every finger, since buttons may have moved.
func layout(size: Vector2, p_two_player: bool) -> void:
	view_size = size
	two_player = p_two_player
	buttons.clear()
	_fingers.clear()
	var r := minf(size.y * 0.11, size.x * 0.07)
	var y := size.y - r * 1.35
	if not two_player:
		_add(0, Kind.LEFT, Vector2(r * 1.4, y), r)
		_add(0, Kind.RIGHT, Vector2(r * 3.8, y), r)
		_add(0, Kind.JUMP, Vector2(size.x - r * 1.7, y - r * 0.2), r * 1.25)
	else:
		_add(0, Kind.LEFT, Vector2(r * 1.3, y), r)
		_add(0, Kind.RIGHT, Vector2(r * 3.5, y), r)
		_add(0, Kind.JUMP, Vector2(r * 2.4, y - r * 2.3), r)
		_add(1, Kind.LEFT, Vector2(size.x - r * 3.5, y), r)
		_add(1, Kind.RIGHT, Vector2(size.x - r * 1.3, y), r)
		_add(1, Kind.JUMP, Vector2(size.x - r * 2.4, y - r * 2.3), r)
	if throw_shown:
		_add_throw_buttons()


## Shows or hides the throw buttons without lifting fingers from the others, so a player
## running into the fight keeps running.
func set_throw(on: bool) -> void:
	if on == throw_shown:
		return
	throw_shown = on
	if on:
		_add_throw_buttons()
		return
	for b in buttons.duplicate():
		if b.kind == Kind.THROW:
			buttons.erase(b)
			for finger in _fingers.keys():
				if _fingers[finger] == b:
					_fingers[finger] = null


func _add_throw_buttons() -> void:
	var r := minf(view_size.y * 0.11, view_size.x * 0.07)
	var y := view_size.y - r * 1.35
	if not two_player:
		_add(0, Kind.THROW, Vector2(view_size.x - r * 4.5, y), r)
	else:
		_add(0, Kind.THROW, Vector2(r * 4.7, y - r * 2.3), r)
		_add(1, Kind.THROW, Vector2(view_size.x - r * 4.7, y - r * 2.3), r)


func _add(player: int, kind: Kind, center: Vector2, radius: float) -> void:
	var b := TouchButton.new()
	b.player = player
	b.kind = kind
	b.center = center
	b.radius = radius
	buttons.append(b)


## The button a touch at `pos` presses, or null.
func button_at(pos: Vector2) -> TouchButton:
	var best: TouchButton = null
	var best_d := INF
	for b in buttons:
		var d := pos.distance_to(b.center)
		if d <= b.radius * HIT_SLOP and d < best_d:
			best = b
			best_d = d
	if best == null and not two_player and pos.x > view_size.x * JUMP_ZONE_X and pos.y > view_size.y * TOP_BAR_Y:
		best = find(0, Kind.JUMP)
	return best


func find(player: int, kind: Kind) -> TouchButton:
	for b in buttons:
		if b.player == player and b.kind == kind:
			return b
	return null


func touch_down(finger: int, pos: Vector2) -> void:
	_fingers[finger] = button_at(pos)


## A finger sliding between ◀ and ▶ switches direction without lifting.
func touch_move(finger: int, pos: Vector2) -> void:
	if _fingers.has(finger):
		_fingers[finger] = button_at(pos)


func touch_up(finger: int) -> void:
	_fingers.erase(finger)


func release_all() -> void:
	_fingers.clear()


func is_held(player: int, kind: Kind) -> bool:
	for b in _fingers.values():
		if b != null and b.player == player and b.kind == kind:
			return true
	return false


func is_button_held(b: TouchButton) -> bool:
	return _fingers.values().has(b)


func move_x(player: int) -> float:
	return (1.0 if is_held(player, Kind.RIGHT) else 0.0) - (1.0 if is_held(player, Kind.LEFT) else 0.0)

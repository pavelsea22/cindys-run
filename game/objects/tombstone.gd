class_name Tombstone
extends Node2D
## A cartoon tombstone that pops out of the ground where a player fell, reads
## "RIP / <name> / 2026-2026", leans a bit, has a carrot left in front of it, and sinks back
## into the ground a few seconds later. Purely visual: no collision, so replays are unaffected.
## Place it with its origin on the floor.

const SIZE := Vector2(40, 50)
const DATES := "2026-2026"
## Seconds from popping up to gone: about as long as the funeral march.
const LIFETIME := 6.0
const RISE_TIME := 0.35
const SINK_TIME := 0.6
## Leans a little, like it was put up in a hurry.
const TILT_DEG := -7.0
const STONE := Color(0.62, 0.64, 0.68)
const STONE_DARK := Color(0.36, 0.37, 0.42)
const INK := Color(0.2, 0.21, 0.25)

var display_name := "Cindy"
var age := 0.0


static func create(name_on_stone: String) -> Tombstone:
	var t := Tombstone.new()
	t.display_name = name_on_stone
	t.name = "Tombstone"
	return t


func _ready() -> void:
	z_index = -1  # behind the players, in front of the sky and clouds
	rotation_degrees = TILT_DEG
	scale = Vector2(1.0, Tombstone.height_scale(0.0))


func _process(dt: float) -> void:
	age += dt
	if age >= LIFETIME:
		queue_free()
		return
	scale.y = Tombstone.height_scale(age)


## How tall the stone stands at `t` seconds: pops up with a little overshoot,
## stands at 1, then sinks back to 0 at the end of LIFETIME.
static func height_scale(t: float) -> float:
	if t <= 0.0 or t >= LIFETIME:
		return 0.0
	if t < RISE_TIME:
		var x := t / RISE_TIME
		return 1.0 + 0.18 * sin(PI * x) - (1.0 - x) * (1.0 - x)  # 0 -> ~1.15 -> 1
	var sink_start := LIFETIME - SINK_TIME
	if t > sink_start:
		var y := (t - sink_start) / SINK_TIME
		return 1.0 - y * y
	return 1.0


func _draw() -> void:
	var w := SIZE.x
	var h := SIZE.y
	var r := w / 2.0
	# Slab with a round top: a rectangle and a half circle, outlined.
	var outline := PackedVector2Array()
	outline.append(Vector2(-r, 0))
	outline.append(Vector2(-r, -h + r))
	for i in range(0, 21):
		var a := PI + PI * i / 20.0
		outline.append(Vector2(cos(a), sin(a)) * r + Vector2(0, -h + r))
	outline.append(Vector2(r, 0))
	draw_colored_polygon(outline, STONE)
	outline.append(outline[0])
	draw_polyline(outline, STONE_DARK, 2.0)
	# A crack, for character.
	draw_polyline(PackedVector2Array([Vector2(r - 6, -h + 14), Vector2(r - 10, -h + 20), Vector2(r - 7, -h + 25)]), STONE_DARK, 1.0)

	var font := ThemeDB.fallback_font
	_centered(font, "RIP", -h + 17, 12, INK)
	_centered(font, display_name, -h + 31, 9 if display_name.length() <= 6 else 7, INK)
	_centered(font, DATES, -h + 42, 7, INK)

	# A carrot left in front, as one does.
	# (On the right: the tilt lifts that side clear of the grass.)
	var c := Vector2(r + 5, 0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3.5), c + Vector2(0, 3.5), c + Vector2(15, 1)]), Color(1.0, 0.55, 0.1))
	draw_line(c, c + Vector2(-6, -4), Color(0.25, 0.65, 0.25), 2.0)
	draw_line(c, c + Vector2(-6, 1), Color(0.25, 0.65, 0.25), 2.0)


func _centered(font: Font, text: String, baseline: float, size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(-width / 2.0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

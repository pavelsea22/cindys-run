class_name CharacterLook
extends Node2D
## Draws a character: its sprite sheet (see CharacterAnim for the frames), or simple shapes
## if it has none. Origin is the center of the hitbox; feet stand on the hitbox bottom.

## The sheet has this many texels per game unit (tools/make_sprites.py); drawn scaled down,
## smoothly, which keeps the generated art's faces clean.
const TEXELS_PER_UNIT := 4.0
## One frame of the sheet, in game units.
const CELL := Vector2(32, 44)
## Sprites are drawn bigger than the hitbox (24 x 28), about 1.3 tiles tall like Kenney's own
## characters; collision is unchanged, so this is purely how they look.
const SPRITE_SCALE := 1.25

var character: CharacterDef
var size := Vector2(24, 28)
## 1 = facing right, -1 = facing left.
var facing := 1:
	set(value):
		facing = value
		queue_redraw()
var easy_mode := false:
	set(value):
		easy_mode = value
		queue_redraw()
## Seconds of carrot power left (0 = none). Glows orange; blinks in the last second.
var power_left := 0.0:
	set(value):
		# Redraw whenever the outline would look different (on/off/blink), not on "big enough"
		# value changes: an approximate comparison once skipped the final change to 0 and left
		# the outline stuck on.
		var was := glow_visible()
		power_left = value
		if glow_visible() != was:
			queue_redraw()
## What the last _draw actually showed (for tests).
var drawn_glow := false
var bubbled := false:
	set(value):
		bubbled = value
		queue_redraw()
## Sprite-sheet frame shown (CharacterAnim).
var anim_frame := 0:
	set(value):
		if value != anim_frame:
			anim_frame = value
			queue_redraw()

var _time := 0.0
var _distance := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Called every physics tick with the body's state; picks the animation frame.
func animate(dt: float, on_floor: bool, velocity: Vector2) -> void:
	_time += dt
	if on_floor:
		_distance += absf(velocity.x) * dt
	anim_frame = CharacterAnim.frame(on_floor, velocity, _time, _distance)


## Carrot-power outline: on while powered, blinking during the last second.
func glow_visible() -> bool:
	return power_left > 0.0 and (power_left > 1.0 or int(power_left * 8.0) % 2 == 0)


func _draw() -> void:
	if character == null:
		return
	var half := size / 2.0
	var body := Rect2(-half, size)

	var sprite := character.sprite_sheet != null
	drawn_glow = glow_visible()
	if drawn_glow:
		if sprite:
			draw_circle(Vector2(0, -6), 26.0, Color(1.0, 0.6, 0.1, 0.45))
			draw_arc(Vector2(0, -6), 26.0, 0.0, TAU, 32, Color(1.0, 0.75, 0.3), 2.0)
		else:
			draw_rect(body.grow(4), Color(1.0, 0.6, 0.1, 0.55))
			draw_rect(body.grow(4), Color(1.0, 0.75, 0.3), false, 2.0)

	if sprite:
		_draw_sprite(half)
	else:
		_draw_shapes(half, body)

	if bubbled:
		draw_circle(Vector2(0, -6), 26.0, Color(0.6, 0.85, 1.0, 0.25))
		draw_arc(Vector2(0, -6), 26.0, 0.0, TAU, 32, Color(0.8, 0.95, 1.0, 0.9), 2.0)
		draw_circle(Vector2(-10, -18), 4.0, Color(1, 1, 1, 0.7))

	if easy_mode:
		# A small green star above the head marks easy mode.
		draw_circle(Vector2(0, -half.y - (24 if sprite else 22)), 4.0, Color(0.3, 0.9, 0.4))


func _draw_sprite(half: Vector2) -> void:
	# Feet on the hitbox bottom; mirror for facing left; shrink texels to game units.
	draw_set_transform(Vector2(0, half.y), 0.0, Vector2(facing, 1) * SPRITE_SCALE / TEXELS_PER_UNIT)
	var cell := CELL * TEXELS_PER_UNIT
	draw_texture_rect_region(character.sprite_sheet,
			Rect2(-cell.x / 2.0, -cell.y, cell.x, cell.y),
			Rect2(anim_frame * cell.x, 0, cell.x, cell.y))
	draw_set_transform(Vector2.ZERO)


func _draw_shapes(half: Vector2, body: Rect2) -> void:
	if character.ears == CharacterDef.Ears.LONG:
		draw_rect(Rect2(-8, -half.y - 14, 5, 16), character.body_color)
		draw_rect(Rect2(3, -half.y - 14, 5, 16), character.body_color)
		draw_rect(Rect2(-7, -half.y - 12, 3, 12), character.ear_color)
		draw_rect(Rect2(4, -half.y - 12, 3, 12), character.ear_color)
	else:
		draw_circle(Vector2(-8, -half.y), 5.0, character.ear_color)
		draw_circle(Vector2(8, -half.y), 5.0, character.ear_color)

	draw_rect(body, character.body_color)
	draw_rect(body, Color(0, 0, 0, 0.6), false, 1.0)
	# Eye on the facing side.
	draw_circle(Vector2(5 * facing, -half.y + 9), 2.5, Color.BLACK)

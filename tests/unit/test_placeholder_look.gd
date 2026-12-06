extends GutTest
## Regression: the carrot-power outline stuck after the power ended (Dec 5). The countdown left
## a tiny positive remainder, and the next change to exactly 0 was skipped as "approximately
## equal", so the outline was never redrawn away.

var look: PlaceholderLook


func before_each() -> void:
	look = PlaceholderLook.new()
	look.character = CharacterDef.cindy()
	add_child_autofree(look)
	await wait_frames(1)


func test_outline_disappears_after_a_tiny_remainder() -> void:
	look.power_left = 0.5
	await wait_frames(2)
	assert_true(look.drawn_glow, "glowing while powered")
	look.power_left = 1e-9  # what the countdown can leave on its last tick
	await wait_frames(2)
	look.power_left = 0.0
	await wait_frames(2)
	assert_false(look.drawn_glow, "outline must be gone once power is 0")


func test_outline_blinks_in_the_last_second() -> void:
	look.power_left = 0.95  # int(0.95 * 8) = 7: blink off
	await wait_frames(2)
	assert_false(look.drawn_glow)
	look.power_left = 0.80  # int(6.4) = 6: blink on
	await wait_frames(2)
	assert_true(look.drawn_glow)

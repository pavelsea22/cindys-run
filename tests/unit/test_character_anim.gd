extends GutTest


func test_stands_still_with_idle_frames() -> void:
	assert_eq(CharacterAnim.frame(true, Vector2.ZERO, 0.0, 0.0), 0)
	assert_eq(CharacterAnim.frame(true, Vector2.ZERO, 0.6, 0.0), 1)
	assert_eq(CharacterAnim.frame(true, Vector2.ZERO, 1.1, 0.0), 0)


func test_runs_through_four_frames_by_distance() -> void:
	var seen: Array[int] = []
	for i in 4:
		seen.append(CharacterAnim.frame(true, Vector2(200, 0), 0.0, i * CharacterAnim.RUN_FRAME_DISTANCE))
	assert_eq(seen, [2, 3, 4, 5])
	assert_eq(CharacterAnim.frame(true, Vector2(-200, 0), 0.0, 4 * CharacterAnim.RUN_FRAME_DISTANCE), 2, "wraps")


func test_creeping_counts_as_standing() -> void:
	assert_eq(CharacterAnim.frame(true, Vector2(5, 0), 0.0, 100.0), 0)


func test_jump_up_then_fall() -> void:
	assert_eq(CharacterAnim.frame(false, Vector2(0, -400), 0.0, 0.0), CharacterAnim.JUMP)
	assert_eq(CharacterAnim.frame(false, Vector2(0, 30), 0.0, 0.0), CharacterAnim.JUMP, "apex hang still looks like a jump")
	assert_eq(CharacterAnim.frame(false, Vector2(0, 300), 0.0, 0.0), CharacterAnim.FALL)

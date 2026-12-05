extends GutTest

const VIEW := Vector2(960, 540)
const MARGIN := Vector2(160, 120)


func test_single_player_is_centered_at_normal_zoom() -> void:
	var f := SharedCamera.frame(PackedVector2Array([Vector2(500, 300)]), VIEW, MARGIN, 0.6, 1.0)
	assert_eq(f.center, Vector2(500, 300))
	assert_eq(f.zoom, 1.0)


func test_centers_between_two_players() -> void:
	var f := SharedCamera.frame(PackedVector2Array([Vector2(100, 300), Vector2(500, 300)]), VIEW, MARGIN, 0.6, 1.0)
	assert_eq(f.center, Vector2(300, 300))


func test_zooms_out_when_players_spread() -> void:
	var f := SharedCamera.frame(PackedVector2Array([Vector2(0, 300), Vector2(1200, 300)]), VIEW, MARGIN, 0.6, 1.0)
	# Box is 1520 px wide -> zoom 960 / 1520.
	assert_almost_eq(f.zoom, 960.0 / 1520.0, 0.001)


func test_zoom_out_is_capped() -> void:
	var f := SharedCamera.frame(PackedVector2Array([Vector2(0, 0), Vector2(5000, 0)]), VIEW, MARGIN, 0.6, 1.0)
	assert_eq(f.zoom, 0.6)


func test_no_targets_is_safe() -> void:
	var f := SharedCamera.frame(PackedVector2Array(), VIEW, MARGIN, 0.6, 1.0)
	assert_eq(f.zoom, 1.0)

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


func test_max_spread_is_what_fits_at_full_zoom_out() -> void:
	# 960 / 0.6 = 1600 wide minus 2 x 160 margin; 540 / 0.6 = 900 tall minus 2 x 120.
	assert_eq(SharedCamera.max_spread(VIEW, MARGIN, 0.6), Vector2(1280, 660))


func test_trailing_player_is_the_one_further_left() -> void:
	var a := Node2D.new()
	var b := Node2D.new()
	a.position = Vector2(100, 0)
	b.position = Vector2(900, 0)
	add_child_autofree(a)
	add_child_autofree(b)
	assert_eq(Level.trailing_player(a, b), a)
	b.position = Vector2(100, 300)  # same x: the lower one is behind
	assert_eq(Level.trailing_player(a, b), b)


const ZONE := Vector2(56, 72)


func test_dead_zone_holds_the_camera_still_for_small_moves() -> void:
	assert_eq(SharedCamera.dead_zone_goal(Vector2(500, 300), Vector2(540, 340), ZONE), Vector2(500, 300))


func test_leaving_the_dead_zone_puts_the_target_on_its_edge() -> void:
	var goal := SharedCamera.dead_zone_goal(Vector2(500, 300), Vector2(600, 300), ZONE)
	assert_eq(goal, Vector2(600 - 56, 300), "camera trails by exactly the zone width")
	goal = SharedCamera.dead_zone_goal(Vector2(500, 300), Vector2(400, 100), ZONE)
	assert_eq(goal, Vector2(400 + 56, 100 + 72))


func test_camera_stops_the_moment_the_player_stops() -> void:
	# Player runs right 3 px per tick for 60 ticks, then stands still.
	var cam := Vector2(500, 300)
	var player := Vector2(500, 300)
	for i in 60:
		player.x += 3.0
		cam = SharedCamera.dead_zone_goal(cam, player, ZONE)
	var after_stop := cam
	for i in 30:
		cam = SharedCamera.dead_zone_goal(cam, player, ZONE)
	assert_eq(cam, after_stop, "no drift after stopping")

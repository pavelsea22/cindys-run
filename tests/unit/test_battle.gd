extends GutTest
## The pure parts of the dragon fight: life meters, the carrot's arc, the throw input and button.


func test_health_counts_down_and_is_safe_for_a_moment_after_a_hit() -> void:
	var h := Health.create(2)
	assert_true(h.hit(1.0))
	assert_false(h.hit(1.0), "still safe")
	h.step(1.0)
	assert_true(h.hit(1.0))
	assert_true(h.is_empty())
	h.refill()
	assert_eq(h.current, 2)


func test_carrot_arc_arrives_on_target() -> void:
	var c: ThrownCarrot = autofree(ThrownCarrot.create(Vector2(0, 0), Vector2(250, -40)))
	var ticks := 0
	while not c.step(1.0 / 60.0) and ticks < 200:
		ticks += 1
	assert_almost_eq(c.position, Vector2(250, -40), Vector2(0.5, 0.5))


func test_throw_survives_the_replay_format() -> void:
	assert_true(InputFrame.from_dict(InputFrame.make(0, false, false, 0, true).to_dict()).throw_held)
	assert_false(InputFrame.make(0, false, false).to_dict().has("t"), "old replay files stay as they were")


func test_throw_button_comes_and_goes_without_lifting_fingers() -> void:
	for two in [false, true]:
		var t := TouchState.new()
		t.layout(Vector2(960, 540), two)
		t.touch_down(0, t.find(0, TouchState.Kind.RIGHT).center)
		t.set_throw(true)
		assert_true(t.is_held(0, TouchState.Kind.RIGHT))
		t.touch_down(1, t.find(0, TouchState.Kind.THROW).center)
		assert_true(t.is_held(0, TouchState.Kind.THROW))
		assert_false(t.is_held(0, TouchState.Kind.JUMP))
		t.set_throw(false)
		assert_null(t.find(0, TouchState.Kind.THROW))
		assert_false(t.is_held(0, TouchState.Kind.THROW))


func test_fireball_grows_then_flickers() -> void:
	var shown: Array[int] = []
	for i in 10:
		shown.append(Fireball.frame_at((i + 0.5) / Fireball.FPS))
	assert_eq(shown, [0, 1, 2, 3, 4, 5, 2, 3, 4, 5] as Array[int])


func test_angel_collapses_first_then_rises() -> void:
	assert_eq(Ascension.frame_at(0.0), Vector2i(0, 0))
	assert_eq(Ascension.frame_at(Ascension.ANGEL_AT - 0.01), Vector2i(7, 0))
	assert_eq(Ascension.rise_at(Ascension.ANGEL_AT), 0.0)
	assert_eq(Ascension.frame_at(Ascension.ANGEL_AT + 0.01), Vector2i(0, 1))
	assert_eq(Ascension.frame_at(Ascension.DURATION - 0.01).y, 1)
	assert_gt(Ascension.rise_at(Ascension.DURATION), 100.0)
	assert_eq(Ascension.alpha_at(Ascension.DURATION), 0.0)


func test_air_fire_always_passes_over_someone_standing() -> void:
	for feet in [0.0, 20.0, 80.0, 300.0]:
		var f: Fireball = autofree(Fireball.new())
		f.position = Vector2(0, -Fireball.air_height(feet))
		assert_false(f.hits(Vector2(0, -PlayerController.HITBOX.y / 2.0)), "feet %s" % feet)
	var level_with_jumper: Fireball = autofree(Fireball.new())
	level_with_jumper.position = Vector2(0, -Fireball.air_height(60.0))
	assert_true(level_with_jumper.hits(Vector2(0, -60.0 - PlayerController.HITBOX.y / 2.0)))


func test_carrot_follows_a_target_that_moves() -> void:
	var c: ThrownCarrot = autofree(ThrownCarrot.create(Vector2.ZERO, Vector2(250, -40)))
	var to := Vector2(250, -40)
	var ticks := 0
	while ticks < 200:
		to.y -= 1.0
		ticks += 1
		if c.step(1.0 / 60.0, to):
			break
	assert_almost_eq(c.position, to, Vector2(2, 2))


func test_walk_assist_stands_its_ground_but_still_jumps_fully() -> void:
	var walk := AutoWalk.new()
	var out := walk.apply(InputFrame.make(0, true, false), true, true, false, false, true)
	assert_eq(out.move_x, 0.0)
	assert_true(out.jump_held)


func test_life_meter_outline_stays_inside_view_at_every_corner() -> void:
	var view: Rect2 = Rect2(0, 0, 480, 270)
	for zoom: float in [0.6, 1.0, 1.6]:
		for width: float in [32.0, 100.0]:
			var half: Vector2 = Vector2(width / 2.0 + 2.0, 5.0) * zoom
			for x: float in [-80.0, 560.0]:
				for y: float in [-70.0, 330.0]:
					var at: Vector2 = LifeMeter.fit_center(Vector2(x, y), Vector2.ONE * zoom, width, view)
					assert_true(view.grow(-5.0).encloses(Rect2(at - half, half * 2.0)))
	assert_eq(LifeMeter.fit_center(view.get_center(), Vector2.ONE, 100.0, view), view.get_center())

extends GutTest

const BOUNDS := Rect2(0, 0, 3328, 576)


func test_two_drifting_layers_of_clouds_in_the_upper_sky() -> void:
	var clouds := Clouds.create(BOUNDS, 42)
	add_child_autofree(clouds)
	var layers := clouds.get_children()
	assert_eq(layers.size(), 2)
	for layer in layers:
		var p := layer as Parallax2D
		assert_lt(p.autoscroll.x, 0.0, "drifts left")
		assert_gt(p.get_child_count(), 3)
		for s in p.get_children():
			assert_lt((s as Sprite2D).position.y, BOUNDS.size.y * 0.65, "clouds stay in the sky")
	var far := layers[0] as Parallax2D
	var near := layers[1] as Parallax2D
	assert_lt(absf(far.autoscroll.x), absf(near.autoscroll.x), "far clouds are slower")
	assert_lt(far.scroll_scale.x, near.scroll_scale.x, "far clouds move less with the camera")


func test_same_seed_gives_the_same_sky() -> void:
	var a := Clouds.create(BOUNDS, 7)
	var b := Clouds.create(BOUNDS, 7)
	add_child_autofree(a)
	add_child_autofree(b)
	var pa: Vector2 = a.get_child(1).get_child(0).position
	var pb: Vector2 = b.get_child(1).get_child(0).position
	assert_eq(pa, pb)


func test_cloud_texture_has_a_shaded_underside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var img := Clouds.make_texture(rng, 30).get_image()
	var mid := img.get_width() / 2
	var px := img.get_pixel(mid, img.get_height() - 1)
	assert_almost_eq(Vector3(px.r, px.g, px.b), Vector3(Clouds.SHADE.r, Clouds.SHADE.g, Clouds.SHADE.b), Vector3.ONE * 0.01, "shaded bottom row")
	assert_eq(img.get_pixel(0, 0).a, 0.0, "transparent corner")

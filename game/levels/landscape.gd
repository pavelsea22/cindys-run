class_name Landscape
extends Node2D
## Static drawing commands on parallax layers. All coordinates are relative to the valley floor.

var winter: bool
var near: bool
var forest: bool
var span: float


static func _layer(bounds: Rect2, speed: float, depth: int) -> Landscape:
	var layer: Parallax2D = Parallax2D.new()
	layer.scroll_scale = Vector2(speed, 1)
	layer.z_index = depth
	var view: Landscape = Landscape.new()
	view.position.y = bounds.end.y - 128
	view.span = bounds.size.x * speed + 1200
	layer.add_child(view)
	return view


static func create(bounds: Rect2, snow: bool) -> Node2D:
	var root: Node2D = Node2D.new()
	for close: bool in [false, true]:
		var view: Landscape = _layer(bounds, 0.56 if close else 0.22, -20 if close else -40)
		view.winter = snow
		view.near = close
		root.add_child(view.get_parent())
	return root


static func canopy(bounds: Rect2) -> Node2D:
	var view: Landscape = _layer(bounds, 0.78, -12)
	view.forest = true
	view.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return view.get_parent() as Node2D


func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 791 if near else 123
	if forest:
		for x: int in range(150, int(span), 430):
			var tree: String = ["palm_vines", "bamboo", "tree", "palm_small"][rng.randi_range(0, 3)]
			LevelArt.stand(self, "jungle", tree, Vector2(x + rng.randf_range(-90, 90), 34),
					rng.randf_range(155, 290), rng.randf() < 0.5)
		return
	if not near:
		for radius: int in [96, 78, 60, 46]:
			draw_circle(Vector2(680, -320), radius, Color(1, 0.99, 0.81, 0.92 if radius == 46 else 0.16), true, -1, true)
	var x: float = -500
	while x < span:
		var h: float = rng.randf_range(110, 200) if near else rng.randf_range(185, 340)
		draw_set_transform(Vector2(x, 0), 0, Vector2(rng.randf_range(0.8, 1.3), h / 250))
		if winter:
			_peak()
		else:
			_butte()
		x += rng.randf_range(158, 300)
	draw_set_transform(Vector2.ZERO)
	if near:
		_valley(rng)


func _shape(points: PackedVector2Array, tint: Color) -> void:
	draw_colored_polygon(points, tint)


func _peak() -> void:
	_shape([Vector2(-320, 60), Vector2(-95, -164), Vector2(0, -250), Vector2(260, 60)],
			Color("95bad5") if near else Color("b2cce4"))
	_shape([Vector2(0, -250), Vector2(83, -171), Vector2(310, 60), Vector2(55, 60),
			Vector2(22, -98), Vector2(-18, -135)], Color("799bc3") if near else Color("9ab7d7"))
	_shape([Vector2(-112, -147), Vector2(-40, -225), Vector2(0, -250), Vector2(83, -171),
			Vector2(48, -188), Vector2(39, -171), Vector2(5, -210), Vector2(-33, -153),
			Vector2(-39, -186)], Color("f5fcff"))


func _butte() -> void:
	var face: Color = Color("e79a69") if near else Color("f3bd8c")
	var shade: Color = Color("c97961") if near else Color("e5a07e")
	_shape([Vector2(-230, 60), Vector2(-102, -84), Vector2(-84, -184), Vector2(-54, -185),
			Vector2(-49, -250), Vector2(58, -250), Vector2(81, -102), Vector2(240, 60)], face)
	_shape([Vector2(22, -250), Vector2(58, -250), Vector2(81, -102), Vector2(117, -99),
			Vector2(240, 60), Vector2(5, 60), Vector2(33, -142)], shade)
	draw_rect(Rect2(-54, -250, 117, 9), face.lightened(0.26))
	draw_rect(Rect2(-50, -221, 75, 6), shade)
	draw_rect(Rect2(-84, -185, 114, 12), face.lightened(0.14))
	draw_rect(Rect2(-87, -156, 42, 5), shade)


func _valley(rng: RandomNumberGenerator) -> void:
	var color: Color = Color("638eaa") if winter else Color("b56352")
	for x: int in range(-300, int(span), 32):
		var y: float = -54 + 21 * sin(x * 0.016) + 14 * cos(x * 0.007)
		draw_circle(Vector2(x, y + 100), 103, color)
		draw_rect(Rect2(x - 16, y + 100, 33, 460), color)
		draw_set_transform(Vector2(x, y + 9), 0, Vector2.ONE * rng.randf_range(0.4, 1.1))
		if winter:
			for tier: int in 3:
				var top: float = -100 + tier * 25
				var w: float = 16 + tier * 6
				_shape([Vector2(0, top), Vector2(w, top + 51), Vector2(-w, top + 51)], color)
				_shape([Vector2(0, top), Vector2(w * 0.65, top + 34), Vector2(-3, top + 26),
						Vector2(-w * 0.65, top + 34)], Color("d3e8ef"))
		elif rng.randf() < 0.16:
			draw_line(Vector2.ZERO, Vector2(0, -79), color, 13, true)
			draw_circle(Vector2(0, -79), 6.5, color)
			for side: int in [-1, 1]:
				var at: Vector2 = Vector2(0, -39 + side * 9)
				draw_polyline([at, at + Vector2(18 * side, -4), at + Vector2(18 * side, -24)], color, 9, true)
	draw_set_transform(Vector2.ZERO)

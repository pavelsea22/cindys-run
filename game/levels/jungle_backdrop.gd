class_name JungleBackdrop
extends Node2D
## What is behind a jungle level: two parallax layers of trees, drawn in code, with hanging
## vines. Purely visual. Same seed = same jungle every time.


class Grove:
	extends Node2D
	## Trees across one repeat: [x, trunk width, crown radius, crown y].
	var trees: Array = []
	var vines: Array = []
	var trunk: Color
	var leaves: Color
	var top := 0.0
	var bottom := 0.0

	func _draw() -> void:
		for t: Array in trees:
			draw_rect(Rect2(t[0] - t[1] / 2.0, t[3], t[1], bottom - t[3]), trunk)
			for puff: Vector2 in [Vector2(0, 0), Vector2(-0.8, 0.3), Vector2(0.8, 0.35), Vector2(-0.35, -0.55), Vector2(0.45, -0.5)]:
				draw_circle(Vector2(t[0], t[3]) + puff * t[2], t[2] * 0.75, leaves)
		for v: Array in vines:
			draw_line(Vector2(v[0], top), Vector2(v[0], v[1]), leaves, 3.0)
			var y: float = top + 20.0
			while y < v[1]:
				draw_circle(Vector2(v[0] + (5.0 if int(y / 28.0) % 2 == 0 else -5.0), y), 4.0, leaves)
				y += 28.0


static func create(bounds: Rect2, seed: int = 1) -> JungleBackdrop:
	var j := JungleBackdrop.new()
	j.name = "JungleBackdrop"
	j.z_index = -50
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	j.add_child(_layer(bounds, rng, 0.3, Color(0.44, 0.66, 0.50), Color(0.47, 0.71, 0.52), 0.50, 150.0, 0))
	j.add_child(_layer(bounds, rng, 0.6, Color(0.36, 0.45, 0.30), Color(0.30, 0.58, 0.36), 0.62, 230.0, 14))
	return j


static func _layer(bounds: Rect2, rng: RandomNumberGenerator, scroll: float, trunk: Color,
		leaves: Color, crown_at: float, spacing: float, vines: int) -> Parallax2D:
	var layer := Parallax2D.new()
	var width := maxf(bounds.size.x * scroll + 1400.0, 1600.0)
	layer.repeat_size = Vector2(width, 0)
	layer.repeat_times = 3
	layer.scroll_scale = Vector2(scroll, 1.0)
	var grove := Grove.new()
	grove.trunk = trunk
	grove.leaves = leaves
	grove.top = bounds.position.y - 64.0
	grove.bottom = bounds.end.y
	var x := 40.0
	while x < width - 40.0:
		grove.trees.append([x, rng.randf_range(14.0, 26.0), rng.randf_range(34.0, 58.0),
				bounds.position.y + bounds.size.y * (crown_at + rng.randf_range(-0.08, 0.06))])
		x += spacing * rng.randf_range(0.6, 1.3)
	for i in vines:
		grove.vines.append([(i + rng.randf()) * width / vines,
				bounds.position.y + bounds.size.y * rng.randf_range(0.3, 0.55)])
	layer.add_child(grove)
	return layer

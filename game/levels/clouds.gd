class_name Clouds
extends Node2D
## Pixel-art clouds drifting slowly across a level's sky, in two parallax layers:
## far clouds are smaller, paler, slower and move less with the camera.
## Purely visual (no physics, no effect on replays). Same seed = same sky every time.

const BODY := Color(1, 1, 1)
const SHADE := Color(0.86, 0.93, 0.98)


class LayerSpec:
	extends RefCounted
	var count: int
	var pixel_scale: float     # screen px per cloud pixel (tiles use 32/18)
	var scroll_scale: float    # how much the layer follows the camera horizontally
	var drift: float           # px/s, negative = leftward
	var alpha: float
	var size_range: Vector2i   # cloud width in pixels, min..max


static func create(bounds: Rect2, seed: int = 1) -> Clouds:
	var c := Clouds.new()
	c.name = "Clouds"
	c.z_index = -50
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var far := LayerSpec.new()
	far.count = 10
	far.pixel_scale = KenneyTiles.WORLD_SCALE * 0.75
	far.scroll_scale = 0.35
	far.drift = -5.0
	far.alpha = 0.6
	far.size_range = Vector2i(18, 28)
	var near := LayerSpec.new()
	near.count = 8
	near.pixel_scale = KenneyTiles.WORLD_SCALE
	near.scroll_scale = 0.6
	near.drift = -11.0
	near.alpha = 0.95
	near.size_range = Vector2i(22, 36)
	for spec in [far, near]:
		c.add_child(_make_layer(spec, bounds, rng))
	return c


static func _make_layer(spec: LayerSpec, bounds: Rect2, rng: RandomNumberGenerator) -> Parallax2D:
	var layer := Parallax2D.new()
	# The layer repeats every `width` px, so clouds drift past forever without running out.
	var width := maxf(bounds.size.x * spec.scroll_scale + 1400.0, 1600.0)
	layer.repeat_size = Vector2(width, 0)
	layer.repeat_times = 3
	layer.scroll_scale = Vector2(spec.scroll_scale, 1.0)
	layer.autoscroll = Vector2(spec.drift, 0)
	# Clouds float in the band of sky the camera actually shows above the players,
	# including the zoomed-in view on phones.
	var sky_top := bounds.position.y + bounds.size.y * 0.3
	var sky_bottom := bounds.position.y + bounds.size.y * 0.6
	for i in spec.count:
		var tex := make_texture(rng, rng.randi_range(spec.size_range.x, spec.size_range.y))
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.scale = Vector2.ONE * spec.pixel_scale
		s.modulate.a = spec.alpha
		# Spread evenly across the repeat width, with some jitter.
		s.position = Vector2((i + rng.randf_range(0.1, 0.8)) * width / spec.count, rng.randf_range(sky_top, sky_bottom))
		layer.add_child(s)
	return layer


## A puffy cloud drawn pixel by pixel: a flat base plus a few overlapping bumps on top,
## shaded on its lowest two rows.
static func make_texture(rng: RandomNumberGenerator, width: int) -> ImageTexture:
	var height := int(width * 0.55) + 2
	var img := Image.create(width, height, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var base_h := maxi(3, int(height * 0.3))
	var base_top := height - base_h
	var bumps := rng.randi_range(2, 3)
	var circles: Array[Vector3] = []  # x, y, radius
	var max_r := float(base_top + 1)
	for b in bumps:
		var x := float(width) * (b + 1) / (bumps + 1) + rng.randf_range(-1.5, 1.5)
		# Middle bumps are the tallest, like a cumulus cloud.
		var middle := 1.0 - absf((b + 0.5) / bumps - 0.5) * 2.0
		var r := minf(max_r, rng.randf_range(0.45, 0.6) * height * (0.75 + 0.35 * middle))
		circles.append(Vector3(x, base_top + 1, r))
	# Rounded ends on the base.
	circles.append(Vector3(base_h * 0.9, height - base_h * 0.5, base_h * 0.75))
	circles.append(Vector3(width - base_h * 0.9, height - base_h * 0.5, base_h * 0.75))
	for y in height:
		for x in width:
			var inside := y >= base_top and x >= int(base_h * 0.9) and x < width - int(base_h * 0.9)
			for c in circles:
				if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(c.x, c.y)) <= c.z:
					inside = true
					break
			if inside:
				img.set_pixel(x, y, SHADE if y >= height - 2 else BODY)
	return ImageTexture.create_from_image(img)

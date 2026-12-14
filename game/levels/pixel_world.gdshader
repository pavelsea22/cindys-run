shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D world : hint_screen_texture, repeat_disable, filter_nearest;
varying flat float block_size;

void vertex() {
	// Sixteen samples per 32-unit tile. Keep blocks whole on fractional window scales.
	block_size = max(1.0, round(2.0 * length(CANVAS_MATRIX[0].xy)));
}

void fragment() {
	vec2 pixel = floor(SCREEN_UV / (SCREEN_PIXEL_SIZE * block_size)) * block_size + floor(block_size * 0.5);
	vec3 rgb = textureLod(world, (pixel + 0.5) * SCREEN_PIXEL_SIZE, 0.0).rgb;
	// Shorten color ramps in painted textures without dithering the sky.
	COLOR = vec4(round(rgb * 31.0) / 31.0, 1.0);
}

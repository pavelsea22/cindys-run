shader_type canvas_item;
uniform bool winter;

// Keep the brushwork and dark outlines of the meadow sheet.
void fragment() {
	vec4 base = COLOR;
	float light = dot(base.rgb, vec3(0.3, 0.6, 0.1));
	float leaf = smoothstep(0.0, 0.09, base.g - base.r);
	vec3 stone = winter ? vec3(0.68, 0.96, 1.37) : vec3(1.20, 0.79, 0.62);
	vec3 rim = winter ? vec3(0.77, 1.04, 1.21) : vec3(1.26, 0.88, 0.38);
	vec3 surface = rim * light + smoothstep(0.16, 0.72, light) * (winter ? 0.35 : 0.12);
	COLOR = vec4(mix(light * stone, surface, leaf), base.a);
}

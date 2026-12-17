shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	VERTEX.xz += CAMERA_POSITION_WORLD.xz;
	world = VERTEX;
}

void fragment() {
	vec2 uv = world.xz * 0.012 - TIME * vec2(0.002, 0.0007);
	float bank = texture(patina, uv + world.y * vec2(0.009, 0.034)).r;
	float drift = texture(patina, uv.yx * 2.4 + world.y * 0.067).r;
	float curl = smoothstep(0.34, 0.69, mix(bank, drift, 0.28));
	float layer = 1.0 - smoothstep(0.1, 2.6 + 4.7 * bank, abs(world.y - 0.67));
	ALBEDO = vec3(0.395, 0.479, 0.5);
	ALPHA = curl * layer * 0.26;
}

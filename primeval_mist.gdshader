shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 uv = world.xz * 0.012 - TIME * vec2(0.002, 0.0007);
	float bank = texture(patina, uv + world.y * vec2(0.009, 0.034)).r;
	float drift = texture(patina, uv.yx * 2.4 + world.y * 0.067).r;
	float curl = smoothstep(0.34, 0.69, mix(bank, drift, 0.28));
	float layer = 1.0 - smoothstep(0.35, 3.8, abs(world.y - 0.85));
	ALBEDO = vec3(0.75, 0.765, 0.77);
	ALPHA = curl * layer * 0.29;
}

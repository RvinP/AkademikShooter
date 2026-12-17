shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	float height = 1.0 - UV.y;
	vec2 flow = UV + vec2(-0.019, 0.046) * TIME + MODEL_MATRIX[3].xz * 0.037;
	float curl = texture(grain, flow * 0.33).r;
	float soot = texture(grain, flow * 0.73 + vec2(0.0, 0.017 * TIME) + curl * 0.082).r;
	float axis = UV.x - 0.36 - height * 0.31 + (curl - 0.5) * 0.18;
	float edge = abs(axis) / (0.12 + height * 0.24);
	float density = smoothstep(0.21, 0.65, curl * 0.55 + soot * 0.65 - edge * 0.45);
	float flame = 1.0 - smoothstep(0.03, 0.25, height + 0.21 * (soot - 0.5));
	ALBEDO = mix(vec3(0.032, 0.037, 0.05) * (0.43 + curl), vec3(1.0, 0.19, 0.022), flame);
	ALPHA = density * smoothstep(0.0, 0.035, height) * (1.0 - smoothstep(0.47, 1.0, height));
}

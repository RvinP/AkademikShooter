shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D fleece : repeat_enable, filter_linear_mipmap;

void vertex() {
	VERTEX.z += (0.25 - 0.52 * exp(-UV.y * 34.0)) * length(MODEL_MATRIX[0].xyz);
	VERTEX.x += UV.y * UV.y * 0.67;
}

void fragment() {
	float t = UV.y;
	vec2 uv = vec2(UV.x * 0.33, t * 0.6 - TIME * 0.17);
	float spray = texture(fleece, uv).r;
	float streak = texture(fleece, uv * vec2(3.2, 1.35)).r;
	float spread = abs(UV.x - 0.5) + (spray - 0.5) * (0.24 + 0.53 * t);
	float white = smoothstep(0.38, 0.75, streak + 0.52 * spread + 0.23 * (spray - 0.5));
	ALBEDO = mix(vec3(0.33, 0.78, 0.928), vec3(0.972, 1.0, 0.985), white);
	ALPHA = (1.0 - smoothstep(0.19, 0.36 + t * 0.09, spread)) * (1.0 - smoothstep(0.49, 1.0, t)) * (0.62 + 0.38 * streak);
}

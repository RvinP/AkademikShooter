shader_type spatial;
render_mode unshaded, cull_disabled;

void vertex() {
	float beat = TIME * 8.0 + UV.y;
	float glide = smoothstep(-0.56, 0.47, sin(TIME * 1.3 + UV.y));
	VERTEX.y += UV.x * (0.23 + 1.31 * glide * sin(beat - UV.x)) + 0.68 * sin(beat * 0.39);
}

void fragment() {
	ALBEDO = vec3(0.095, 0.127, 0.222);
}

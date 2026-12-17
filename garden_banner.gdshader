shader_type spatial;
render_mode cull_disabled;

void vertex() {
	float phase = TIME * 3.2 - UV.x * 8.0 + VERTEX.x;
	VERTEX.z += UV.x * (0.41 * sin(phase) + 0.18 * cos(2.0 * phase + UV.y));
	VERTEX.y += UV.x * (0.26 * cos(phase) + 0.15 * sin(phase * 2.0));
	VERTEX.x -= smoothstep(0.73, 1.0, UV.x) * (1.0 - abs(UV.y * 2.0 - 1.0)) * 0.84;
}

void fragment() {
	float border = min(min(UV.y, 1.0 - UV.y), abs(UV.x - 0.21));
	ALBEDO = mix(vec3(1.0, 0.74, 0.22), COLOR.rgb, smoothstep(0.02, 0.06, border));
	EMISSION = ALBEDO * 0.22;
}

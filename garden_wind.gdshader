shader_type spatial;
render_mode cull_disabled;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float phase = dot(root.xz, vec2(0.73, 0.39)) - 1.93 * TIME;
	float lean = 0.074 + 0.123 * sin(phase) + 0.054 * sin(phase * 2.4 - root.z);
	VERTEX += vec3(lean, 0.0, lean * 0.39) * mat3(MODEL_MATRIX) * UV.y * UV.y;
	vec3 tint = mix(INSTANCE_CUSTOM.rgb, COLOR.rgb, COLOR.a);
	COLOR.rgb = mix(vec3(0.075, 0.22, 0.105), tint, max(UV.x, smoothstep(0.0, 0.79, UV.y)));
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz + NORMAL * 0.24);
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * (0.085 + 0.56 * UV.x);
	ROUGHNESS = 0.87;
}

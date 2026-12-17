shader_type spatial;
render_mode cull_disabled;

void vertex() {
	vec3 world = MODEL_MATRIX[3].xyz;
	float phase = dot(world.xz, vec2(0.54, 0.3)) - TIME * 1.83;
	float wind = 0.087 + 0.098 * sin(phase) + 0.051 * sin(phase * 2.71 + world.z);
	vec3 drift = vec3(wind, 0.0, wind * 0.44);
	VERTEX += drift * mat3(MODEL_MATRIX) * UV.y * UV.y;
	COLOR.rgb = mix(vec3(0.114, 0.1, 0.068), COLOR.rgb, UV.y);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + NORMAL * 0.27);
}

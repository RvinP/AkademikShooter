shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, fog_disabled;

uniform float age;
varying float light;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	float phase = pos.z + age * 0.71;
	float seed = fract(pos.y);
	pos += vec3(0.58 * sin(phase), age * (0.21 + seed), 0.41 * cos(phase));
	vec3 offset = mod(pos - CAMERA_POSITION_WORLD + 50.0, 100.0) - 50.0;
	float d = length(offset);
	light = smoothstep(1.0, 7.0, d) * (1.0 - smoothstep(27.0, 50.0, d)) * (0.26 + 0.58 * seed);
	VERTEX = mat3(VIEW_MATRIX) * offset + VERTEX * (0.13 + 0.24 * seed);
}

void fragment() {
	float r = length(UV - 0.5);
	ALBEDO = vec3(0.42, 0.79, 0.82);
	ALPHA = light * (1.0 - smoothstep(0.07, 0.5, r));
}

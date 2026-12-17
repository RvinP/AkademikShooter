shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, fog_disabled;

uniform float age;
uniform float current = 0.0;
varying float light;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	float phase = pos.z + age * 0.71;
	float seed = fract(pos.y);
	pos += vec3(0.58 * sin(phase), age * (0.21 + seed), 0.41 * cos(phase));
	pos.x += current * (age + 1.1 * cos(phase + pos.y));
	vec3 offset = mod(pos - CAMERA_POSITION_WORLD + 50.0, 100.0) - 50.0;
	float d = length(offset);
	light = smoothstep(1.0, 7.0, d) * (1.0 - smoothstep(27.0, 50.0, d)) * (0.26 + 0.58 * seed);
	vec3 flake = VERTEX * (0.13 + 0.24 * seed);
	if (seed > 0.86 && current != 0.0) {
		flake.x *= 2.8 + 1.9 * sin(phase);
		flake.y *= 0.6;
		flake.xy = mat2(vec2(cos(phase), sin(phase)), vec2(-sin(phase), cos(phase))) * flake.xy;
	}
	VERTEX = mat3(VIEW_MATRIX) * offset + flake;
}

void fragment() {
	float r = length(UV - 0.5);
	ALBEDO = vec3(0.42, 0.79, 0.82);
	ALPHA = light * (1.0 - smoothstep(0.07, 0.5, r));
}

shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, fog_disabled;

uniform float age;
uniform float current;
uniform float daylight;
uniform vec3 lamp;
varying float light;
varying float blur;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	float seed = fract(pos.y);
	float phase = pos.z + age * (0.47 + seed * 0.58);
	bool close_layer = fract(pos.x) < 0.21;
	float reach = close_layer ? 11.0 : 50.0;
	pos += vec3(0.36 * sin(phase), age * (0.19 - seed * 0.61), 0.31 * cos(phase));
	pos.x += current * (age + 1.1 * cos(phase + pos.y));
	vec3 offset = mod(pos - CAMERA_POSITION_WORLD + reach, 2.0 * reach) - reach;
	vec3 eye = mat3(VIEW_MATRIX) * offset;
	float d = length(eye);
	float radius = length(eye.xy - lamp.xy) / max(-eye.z * lamp.z, 0.001);
	float beam = 1.0 - smoothstep(0.09, 1.08, radius);
	float fade = smoothstep(0.85, 2.6, d) * (1.0 - smoothstep(reach * 0.58, reach, d));
	float flash = 0.64 + 0.36 * sin(phase * 2.7);
	light = fade * (0.09 + daylight * 0.29 + beam * 0.63 * flash) * (0.35 + seed * 0.65);
	blur = 1.0 - smoothstep(1.0, 4.6, d);
	vec3 flake = VERTEX * (0.32 + 0.68 * seed) * (close_layer ? 0.066 : 0.29);
	flake *= 1.0 + blur * 0.8;
	if (seed > 0.86 && current != 0.0) {
		flake.x *= 2.1 + 1.1 * sin(phase);
		flake.y *= 0.6;
		flake.xy = mat2(vec2(cos(phase), sin(phase)), vec2(-sin(phase), cos(phase))) * flake.xy;
	}
	VERTEX = eye + flake;
}

void fragment() {
	float r = length(UV - 0.5);
	ALBEDO = vec3(0.61, 0.85, 0.84);
	ALPHA = light * (1.0 - smoothstep(0.04 + blur * 0.2, 0.5, r)) * (1.0 - 0.78 * blur);
}

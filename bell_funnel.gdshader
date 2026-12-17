shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

uniform float charge;
uniform vec3 target;
uniform float reach;
varying vec2 drift;

void vertex() {
	float t = VERTEX.y + 0.5;
	float r = mix(10.0 + charge * 3.0, reach, smoothstep(0.0, 0.64, t));
	vec2 axis = target.xy * smoothstep(0.0, 0.64, t);
	VERTEX = vec3(axis + r * VERTEX.xz, t * (target.z + 4.0));
	drift = vec2(UV.x * TAU, t);
}

void fragment() {
	float f = drift.y + charge * (1.2 + charge);
	float curl = drift.x * 7.0 - f * 35.0 + sin(drift.x * 4.0 + f * 26.0);
	float jets = pow(0.5 + 0.5 * cos(curl), 12.0);
	float foam = pow(0.5 + 0.5 * sin(f * 68.0 + sin(curl)), 8.0);
	float surge = smoothstep(drift.y - 0.14, drift.y + 0.04, charge * 1.68);
	ALBEDO = mix(vec3(0.26, 0.87, 0.95), vec3(1.0, 0.23, 0.12), charge * charge);
	ALPHA = (0.018 + 0.31 * jets + foam * 0.095) * surge;
}

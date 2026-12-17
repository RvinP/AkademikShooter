shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float charge;
uniform float gap_radius;
varying vec2 water;

void vertex() {
	water = VERTEX.xy;
}

void fragment() {
	float d = abs(water.x) - gap_radius;
	float p = water.y * 0.88 + charge * 13.0;
	float arc = length(water) * 0.72 - charge * 31.0;
	float eddy = sin(p + sin(d * 0.45)) + 0.38 * sin(arc * 2.0 + d);
	float ridges = pow(0.5 + 0.5 * sin(arc + eddy * 0.84), 7.0);
	float shock = smoothstep(0.0, 0.18, charge);
	float edge = 1.0 - smoothstep(0.16, 1.15 + 0.36 * eddy, d);
	vec3 wave = mix(vec3(0.29, 0.035, 0.066), vec3(1.0, 0.38, 0.21), ridges);
	ALBEDO = mix(wave, vec3(0.64, 1.0, 0.94), edge);
	ALPHA = step(0.0, d) * max(edge * 0.96, (0.23 + 0.36 * ridges + 0.06 * eddy) * shock);
}

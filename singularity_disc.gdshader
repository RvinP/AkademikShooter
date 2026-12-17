shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float spin;
varying vec2 orbit;

void vertex() {
	orbit = VERTEX.xz;
}

void fragment() {
	float r = length(orbit);
	float angle = atan(orbit.y, orbit.x) - spin * 15.0;
	float shear = angle + r * 2.6;
	float current = sin(shear * 3.0) + 0.45 * sin(shear * 7.0 - spin * 9.0);
	float stream = r + 0.054 * current + 0.017 * sin(shear * 11.0 + r * 12.0);
	float vein = sin(stream * 38.0 + angle * 2.0) + 0.55 * sin(stream * 61.0 - angle * 3.0);
	float lava = 0.49 + 0.28 * vein + 0.16 * sin(shear * 6.0 + r * 5.0);
	float heat = lava + 0.54 * (1.55 - stream) + 0.23 * current;
	vec3 iron = mix(vec3(0.18, 0.003, 0.022), vec3(1.0, 0.12, 0.015), smoothstep(-0.15, 0.52, heat));
	ALBEDO = mix(iron, vec3(1.0, 0.96, 0.71), smoothstep(0.48, 1.18, heat));
	ALPHA = smoothstep(0.99, 1.08, r) * (1.0 - smoothstep(1.65, 2.47, stream));
	ALPHA *= 0.28 + 0.72 * smoothstep(-0.28, 0.39, heat);
}

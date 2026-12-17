shader_type spatial;
render_mode cull_disabled;

void vertex() {
	float wave = TIME * 1.31 + VERTEX.x * 0.39 + VERTEX.z * 0.23;
	VERTEX.y += (0.25 * sin(wave) + 0.13 * sin(1.76 * wave)) * UV.y;
}

float filament(float a, float width) {
	float aa = max(fwidth(a), 0.001);
	return 1.0 - smoothstep(width - aa, width + aa, abs(fract(a + 0.5) - 0.5));
}

void fragment() {
	float side = abs(UV.x);
	float t = UV.y;
	float branch = 6.7 * t - side * (0.86 + side * 0.78) * (1.0 - t * 0.44);
	float rib = filament(branch, 0.029) * (1.0 - side * 0.59);
	float net = filament(19.0 * side + 3.0 * cos(branch * 3.14), 0.054);
	float vein = 1.0 - smoothstep(0.013, 0.037, side * (0.47 + t));
	float edge = smoothstep(0.92, 1.0, side);
	float structure = max(vein, rib + 0.23 * net);
	vec3 lime = vec3(0.89, 0.96, 0.36);
	vec3 blade = mix(COLOR.rgb, lime, t * 0.21 + 0.045 * sin(branch * 6.283));
	blade = mix(blade, lime, max(0.74 * structure, edge * 0.61));
	ALBEDO = blade;
	EMISSION = blade * (0.16 + 0.24 * side + 0.14 * structure);
	ALPHA = 0.86 + 0.12 * structure - 0.09 * side;
	ROUGHNESS = 0.56;
}

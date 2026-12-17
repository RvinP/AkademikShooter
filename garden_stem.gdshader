shader_type spatial;

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	float turn = atan(UV.y, UV.x) + 0.017 * height;
	float rib = 0.5 + 0.5 * sin(turn * 18.0 + 0.31 * sin(height * 0.93));
	float fiber = 0.5 + 0.5 * sin(turn * 51.0 + sin(height * 0.53));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = COLOR.rgb * (0.78 + 0.17 * rib + 0.12 * fiber);
	EMISSION = COLOR.rgb * (0.045 + 0.35 * rim);
	ROUGHNESS = 0.48;
}

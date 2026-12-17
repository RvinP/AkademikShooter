shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float phase;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	if (COLOR.a >= 0.49) {
		float loose = 1.0 - smoothstep(-8.0, 46.0, rest.y);
		float drift = phase * 0.89 + rest.y * 0.127 + rest.x * 0.083;
		VERTEX.x += loose * (1.21 * sin(drift) + 0.31 * sin(2.7 * drift));
		VERTEX.z += loose * cos(1.34 * drift + rest.z * 0.11);
	}
}

void fragment() {
	int layer = int(round(16.0 * COLOR.a)) % 8;
	vec2 uv = vec2(rest.x + 0.61 * rest.z, rest.y - 0.32 * rest.z);
	vec3 stain = texture(grain, uv * 0.038).rgb;
	vec3 pits = texture(grain, uv.yx * 0.18 + stain.r * 0.03).rgb;
	vec3 tint = OUTPUT_IS_SRGB ? COLOR.rgb : COLOR.rgb * COLOR.rgb;
	float relief = 0.045 * pits.b;
	float wear = smoothstep(0.51, 0.8, 0.49 * stain.r + 0.32 * pits.r + 0.24 * stain.g);
	float rim = 1.0 - abs(dot(VIEW, NORMAL));
	ROUGHNESS = 0.72;
	SPECULAR = 0.23;
	if (layer == 0) {
		float thread = texture(grain, uv.yx * vec2(0.026, 0.33)).r;
		tint *= 0.54 + 0.68 * thread + 0.36 * pits.g;
		tint += vec3(0.083, 0.064, 0.079) * wear;
		relief += 0.14 * thread;
		EMISSION = vec3(0.036, 0.046, 0.11) * rim * rim;
	} else if (layer == 1) {
		float craze = 1.0 - smoothstep(0.002, 0.026, abs(0.44 - pits.r));
		tint *= vec3(1.0) - wear * vec3(0.18, 0.39, 0.43) - 0.085 * craze;
		relief -= 0.029 * craze + 0.065 * wear;
		ROUGHNESS = 0.39 + 0.31 * stain.b;
		EMISSION = tint * 0.13;
	} else if (layer == 2) {
		tint *= 0.84 + 0.36 * pits.g;
		METALLIC = 0.51 - 0.37 * wear;
		ROUGHNESS = 0.32 + 0.42 * wear;
		relief += 0.086 * wear;
	} else if (layer == 3) {
		ROUGHNESS = 0.18;
		SPECULAR = 0.54;
		EMISSION = tint * (0.32 + 0.13 * sin(2.2 * phase + rest.y * 0.41));
	} else if (layer == 4) {
		EMISSION = tint * (1.63 + 0.27 * sin(phase * 2.2));
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.57 * slope);
	ALBEDO = tint * (0.71 + 0.41 * stain.r + 0.19 * pits.b);
}

shader_type sky;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 eye = EYEDIR;
	float height = max(0.0, eye.y);
	float ember = exp(-height * 4.1);
	vec3 horizon = mix(vec3(0.092, 0.094, 0.106), vec3(0.94, 0.26, 0.056), ember);
	if (AT_CUBEMAP_PASS) {
		COLOR = horizon;
	} else {
		vec2 uv = eye.xz / (0.28 + height) * 0.36;
		float smoke = texture(clouds, uv).r;
		float billow = texture(clouds, uv * 2.2 + smoke * 0.24).r;
		float ash = texture(clouds, uv * 5.6 + billow * 0.16).r;
		float bank = smoke * 0.59 + billow * 0.28 + ash * 0.13;
		vec3 storm = mix(vec3(0.042, 0.04, 0.05), vec3(0.29, 0.279, 0.28), smoothstep(0.24, 0.76, bank));
		storm += vec3(0.57, 0.19, 0.06) * ember * (0.35 + billow);
		vec3 c = mix(horizon, storm, smoothstep(0.27, 0.57, bank));
		vec3 light = normalize(vec3(11.5, 81.315, -128.0) - POSITION);
		float d = distance(light, eye);
		float rift = d + (bank - 0.5) * 0.48;
		float rim = exp(-abs(rift - 0.18) * 14.0);
		float glow = exp(-d * 4.7);
		c += vec3(0.96, 0.62, 0.25) * (0.58 * rim + 0.84 * glow);
		c = mix(c, vec3(1.5, 1.22, 0.82) * (0.57 + 0.51 * glow), 1.0 - smoothstep(0.014, 0.23, rift));
		COLOR = c;
	}
}

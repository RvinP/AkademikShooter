shader_type sky;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 eye = EYEDIR;
	float height = max(0.0, eye.y);
	vec2 uv = eye.xz / (0.17 + height) * 0.37;
	float smoke = texture(clouds, uv).r;
	float rift = texture(clouds, uv * 2.4 + smoke * 0.18).r;
	float ash = smoke * 0.65 + rift * 0.35;
	float ember = exp(-height * 3.2);
	vec3 light = normalize(vec3(0.84, 0.55, -1.0));
	float d = distance(light, eye);
	float corona = exp(-abs(d - 0.093) * 7.5);
	vec3 c = mix(vec3(0.087, 0.061, 0.145), vec3(1.0, 0.258, 0.078), ember);
	c += vec3(0.95, 0.35, 0.095) * corona;
	c = mix(c, vec3(0.07, 0.046, 0.11) + 0.14 * ember, smoothstep(0.37, 0.67, ash) * 0.91);
	c += vec3(1.0, 0.37, 0.16) * smoothstep(0.39, 0.67, rift) * (0.31 * corona + 0.61 * ember);
	c = mix(vec3(0.084, 0.012, 0.028), c, smoothstep(0.089, 0.092, d));
	c += vec3(1.0, 0.74, 0.26) * exp(-abs(d - 0.093) * 170.0) * (1.45 - ash);
	COLOR = c;
}

shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	float metal = COLOR.a;
	vec2 uv = UV + UV2.y;
	float mottle = texture(grain, uv * vec2(2.0, 1.2)).r;
	float streak = texture(grain, uv * vec2(7.0, 0.62) + mottle * 0.064).r;
	float grit = texture(grain, uv * 9.0).r;
	float pits = smoothstep(0.58, 0.74, grit + 0.23 * (streak - 0.5));
	float lip = smoothstep(0.1, 0.89, UV2.x + (grit - 0.5) * 0.66);
	float recess = smoothstep(0.03, 0.65, -UV2.x);
	float stain = smoothstep(0.46, 0.67, mottle * 0.6 + streak * 0.4 + 0.12 * pits + 0.17 * recess - 0.15 * lip);
	float root = smoothstep(0.01, 0.48, UV.y + 0.2 * (streak - 0.5));
	vec3 horn = mix(vec3(0.31, 0.16, 0.1), vec3(1.04, 0.98, 0.87), root);
	vec3 patina = mix(vec3(0.17, 0.065, 0.032), vec3(0.055, 0.16, 0.125), smoothstep(0.51, 0.73, mottle));
	vec3 base = COLOR.rgb * mix(horn, vec3(1.0), metal);
	base = mix(base, mix(base * vec3(0.52, 0.32, 0.21), patina, metal), stain);
	base *= (0.44 + 0.63 * streak + 0.39 * grit) * (1.0 - 0.42 * recess - 0.37 * pits);
	ALBEDO = base + lip * metal * vec3(0.16, 0.13, 0.094);
	METALLIC = metal * (0.84 - 0.71 * stain);
	ROUGHNESS = clamp(0.57 - 0.15 * metal + 0.3 * stain + 0.19 * grit - 0.2 * lip, 0.27, 0.91);
	float relief = 0.003 * streak + 0.002 * grit - 0.0026 * pits;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - slope);
}

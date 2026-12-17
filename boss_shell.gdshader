shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	float metal = COLOR.a;
	float oxide = texture(grain, UV * vec2(1.7, 1.2)).r;
	float streak = texture(grain, UV * vec2(8.0, 0.65)).r;
	float pits = texture(grain, UV * 11.0).r;
	float stain = smoothstep(0.45, 0.68, oxide * 0.55 + streak * 0.3 + pits * 0.15);
	float root = smoothstep(0.01, 0.48, UV.y + 0.17 * (streak - 0.5));
	vec3 horn = mix(vec3(0.28, 0.12, 0.085), vec3(1.16, 1.1, 0.94), root);
	vec3 patina = mix(vec3(0.23, 0.105, 0.052), vec3(0.09, 0.25, 0.22), oxide);
	vec3 base = COLOR.rgb * mix(horn, vec3(1.0), metal);
	ALBEDO = mix(base, patina, stain * metal) * (0.48 + 0.42 * streak + 0.55 * pits);
	METALLIC = metal * (0.83 - 0.71 * stain);
	ROUGHNESS = clamp(0.79 - 0.32 * metal + 0.24 * stain - 0.18 * pits, 0.32, 0.94);
	NORMAL_MAP = vec3(0.5 + 0.33 * (streak - 0.5), 0.5 + 0.42 * (pits - 0.5), 1.0);
}

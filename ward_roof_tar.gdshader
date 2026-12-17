shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = (UV - 0.5) * 36.0;
	float grit = texture(grain, p * 1.37).r;
	float gravel = texture(grain, p * 0.34).r;
	float water = texture(grain, p * 0.017).r;
	float stain = texture(grain, p * 0.048).r;
	vec2 sheet = p / vec2(1.25, 6.0);
	sheet.y += floor(sheet.x) * 0.37;
	vec2 lap = abs(fract(sheet + 0.5) - 0.5) * vec2(1.25, 6.0);
	float seam = 1.0 - smoothstep(0.013, 0.042, min(lap.x, lap.y));
	float wet = smoothstep(0.54, 0.64, water + gravel * 0.11);
	vec3 tar = vec3(0.29, 0.34, 0.37) * (0.32 + grit * 0.6 + gravel * 0.42 + stain * 0.38 - seam * 0.24 - wet * 0.16);
	vec2 q = abs(p);
	float ring = abs(length(p) - 7.3) - 0.23;
	float h = max(max(q.x - 2.45, q.y - 3.8), min(1.62 - q.x, q.y - 0.42));
	float paint = 1.0 - smoothstep(-0.02, 0.03, min(ring, h));
	paint *= smoothstep(0.4, 0.62, stain * 0.34 + gravel * 0.36 + grit * 0.38);
	tar = mix(tar, vec3(0.91, 0.82, 0.63) * (0.65 + grit * 0.44), paint);
	float trail = p.x - 4.1 * sin(p.y * 0.34 + 0.7) - 0.23 * p.y;
	float wound = abs(trail) - 1.22;
	float spray = texture(grain, vec2(trail * 0.54, p.y * 0.038)).r;
	float pool = length((p + vec2(4.4, 5.1)) * vec2(0.68, 1.0)) - 2.36;
	float edge = min(wound, pool) + (water - 0.5) * 3.7 + (stain - 0.5) * 2.7 + (spray - 0.5) * 1.3;
	float blood = 1.0 - smoothstep(-0.12, 0.04, edge + (gravel - 0.5) * 0.51);
	blood = max(blood, smoothstep(0.76, 0.86, gravel + 0.21 * grit - max(edge, 0.0) * 0.13));
	vec3 clot = mix(vec3(0.31, 0.009, 0.019), vec3(0.84, 0.038, 0.025), smoothstep(0.12, 0.86, stain + edge * 0.14));
	ALBEDO = mix(tar, clot, blood);
	EMISSION = clot * blood * 0.092;
	ROUGHNESS = mix(0.87 - wet * 0.61, 0.17 + stain * 0.18, blood);
	vec3 bump = vec3(gravel - 0.5, 0.0, grit - 0.5);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz * mix(0.27, 0.054, max(blood, wet)));
}

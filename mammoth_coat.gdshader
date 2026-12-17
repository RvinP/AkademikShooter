shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	float coat = smoothstep(0.52, 0.96, COLOR.a);
	float leather = 1.0 - smoothstep(0.02, 0.16, abs(COLOR.a - 0.5));
	float tooth = 1.0 - smoothstep(0.02, 0.12, abs(COLOR.a - 0.25));
	float wet = 1.0 - smoothstep(0.0, 0.12, COLOR.a);
	float stain = texture(grain, UV * 0.23).r;
	vec2 flow = UV + vec2(stain - 0.5, 0.0) * 0.084;
	float locks = texture(grain, flow * vec2(0.87, 0.16)).r;
	float hair = texture(grain, flow * vec2(4.7, 0.31) + locks * 0.022).r;
	float crease = texture(grain, UV * vec2(0.68, 3.2) + stain * 0.08).r;
	float nap = (locks - 0.5) * 0.87 + (hair - 0.5) * 1.16;
	float ridge = (crease - 0.5) * leather;
	float relief = 0.012 * coat * nap + 0.011 * ridge + 0.001 * tooth * hair;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.68 * slope);
	vec3 tint = COLOR.rgb * (1.0 + (stain - 0.5) * (0.63 - 0.36 * tooth));
	tint *= max(0.25, 1.0 + nap * coat + 0.74 * ridge + 0.13 * tooth * nap);
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = tint;
	ROUGHNESS = 0.95 - 0.22 * leather - 0.42 * tooth - 0.81 * wet;
	SPECULAR = 0.2 + 0.26 * tooth + 0.43 * wet;
	EMISSION = tint * (0.095 + 0.18 * coat * rim * rim);
}

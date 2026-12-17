shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float charge;
uniform float flash;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	vec2 uv = vec2(skin.x + 0.53 * skin.y, skin.z - 0.72 * skin.y);
	float mottling = texture(grain, uv * 0.068).r;
	float fiber = texture(grain, uv * vec2(0.74, 0.17) + 0.15 * mottling).r;
	float pits = texture(grain, uv * 2.85).r;
	float vein = 1.0 - smoothstep(0.006, 0.038, abs(fiber + 0.19 * mottling - 0.54));
	float fold = sin(52.0 * skin.z + 24.0 * mottling + 5.0 * fiber);
	float relief = 0.029 * fiber + 0.006 * pits + 0.005 * fold + 0.008 * vein;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.73 * slope);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float oil = smoothstep(0.38, 0.67, pits + 0.17 * fiber);
	float enamel = smoothstep(0.49, 0.78, COLOR.g);
	vec3 tissue = COLOR.rgb * (0.25 + 0.88 * mottling + 0.48 * fiber + 0.1 * fold);
	tissue *= vec3(1.0) - (1.0 - enamel) * vein * vec3(0.24, 0.62, 0.47);
	ALBEDO = tissue;
	SPECULAR = 0.48;
	ROUGHNESS = 0.43 - 0.24 * oil + 0.08 * enamel;
	EMISSION = tissue * (0.095 + 0.21 * enamel) + vec3(0.17, 0.18, 0.22) * rim * (0.31 + oil);
	EMISSION += COLOR.a * COLOR.a * vec3(1.6, 0.38, 0.095) * (0.74 + charge + fiber);
	EMISSION += vec3(1.45, 0.86, 0.54) * flash;
}

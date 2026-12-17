shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform vec3 pallor : source_color;
uniform vec3 embers : source_color;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 pigment = OUTPUT_IS_SRGB ? sqrt(COLOR.rgb) : COLOR.rgb;
	float enamel = smoothstep(0.44, 0.63, COLOR.a);
	float eye = smoothstep(0.82, 0.99, COLOR.a);
	float raw = smoothstep(0.12, 0.29, COLOR.a) * (1.0 - enamel);
	vec2 uv = vec2(local.x + local.z * 0.62, local.y - local.z * 0.38);
	vec3 cloud = texture(patina, uv * 1.77).rgb;
	float fiber = texture(patina, uv.yx * vec2(0.85, 3.27) + 0.027 * cloud.bg).r;
	float pores = texture(patina, vec2(local.z - local.x, local.y) * 9.1).b;
	float crust = smoothstep(0.51, 0.74, cloud.g * 0.65 + fiber * 0.35);
	float split = 1.0 - smoothstep(0.16, 0.34, fiber * 0.74 + cloud.r * 0.26);
	float stain = smoothstep(0.42, 0.71, cloud.r * 0.69 + pores * 0.31) * (1.0 - 0.71 * enamel);
	float wet = max(stain, raw) * (1.0 - crust);
	vec3 tissue = pigment * mix(pallor, vec3(1.0), enamel * 0.85);
	tissue *= mix(vec3(1.0), vec3(0.76, 0.23, 0.19), stain);
	tissue *= 0.55 + 0.53 * fiber + 0.4 * pores - 0.28 * split + 0.21 * crust;
	float relief = (0.008 * fiber - 0.014 * split + 0.006 * pores + 0.012 * crust) * (1.0 - 0.47 * enamel);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.69 * slope);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(tissue, pigment, eye);
	ROUGHNESS = mix(0.92 - 0.38 * wet - 0.16 * enamel, 0.21, eye);
	SPECULAR = 0.19 + wet * 0.16;
	float bounce = max(0.0, dot(NORMAL, vec3(0.58, 0.31, 0.75)));
	vec3 heat = vec3(1.0, 0.48, 0.33) * bounce * bounce;
	EMISSION = tissue * (0.32 + heat) + vec3(0.135, 0.09, 0.078) * rim + embers * pigment * eye * 2.8;
}

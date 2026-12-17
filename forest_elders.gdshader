shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 bark = vec3(1.0);
uniform vec4 light_color = vec4(0.0);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 tint = OUTPUT_IS_SRGB ? sqrt(COLOR.rgb) : COLOR.rgb;
	tint = mix(tint * bark, light_color.rgb, light_color.a * COLOR.a);
	vec2 uv = vec2(local.x + 0.53 * local.z, local.y - 0.39 * local.z);
	vec3 rot = texture(grain, uv * 0.19).rgb;
	float fiber = texture(grain, uv.yx * vec2(0.083, 0.42) + rot.r * 0.041).r;
	float pores = texture(grain, vec2(local.z - local.x, local.y) * 0.82).b;
	float split = 1.0 - smoothstep(0.17, 0.38, fiber * 0.74 + rot.r * 0.26);
	float stain = smoothstep(0.48, 0.73, rot.r * 0.77 + pores * 0.23);
	vec3 hide = tint * mix(vec3(0.86, 0.94, 0.88), vec3(0.68, 0.29, 0.21), stain);
	hide *= 0.43 + 0.66 * fiber + 0.42 * pores - 0.26 * split;
	float relief = (0.012 * fiber - 0.023 * split + 0.007 * pores) * (1.0 - COLOR.a);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.66 * slope);
	ROUGHNESS = mix(0.92 - 0.33 * stain, 0.19, COLOR.a);
	SPECULAR = 0.23;
	ALBEDO = mix(hide, tint, COLOR.a);
	float rim = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 3.0);
	EMISSION = mix(hide * 0.24 + vec3(0.07, 0.09, 0.10) * rim, tint * 1.37, COLOR.a);
}

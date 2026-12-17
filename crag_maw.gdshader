shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 hide;

void vertex() {
	hide = VERTEX;
}

void fragment() {
	vec2 uv = vec2(hide.x + hide.z * 0.81 - hide.y * 0.42, hide.y + hide.z * 0.37);
	float cloud = texture(grain, uv * 0.14).r;
	float flecks = texture(grain, vec2(hide.z - hide.x * 0.67, hide.y + hide.x * 0.53) * 0.33).r;
	float nap = texture(grain, uv * vec2(2.4, 0.39) + cloud * 0.23).r;
	float hair = texture(grain, uv * vec2(9.0, 0.72) + nap * 0.08).r;
	float spots = smoothstep(0.55, 0.69, flecks + 0.17 * (nap - 0.5));
	float wet = smoothstep(0.0, 0.046, COLOR.a);
	float shine = smoothstep(0.22, 0.71, COLOR.a);
	float relief = mix(0.006 * nap + 0.003 * hair, 0.001 * flecks, wet);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.63 * slope);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float coat = (0.15 + cloud * 0.48 + nap * 0.53 + hair * 0.66) * (1.0 - spots * 0.58);
	ALBEDO = COLOR.rgb * mix(coat, 0.74 + 0.44 * cloud, wet);
	ROUGHNESS = mix(0.86, 0.13 + flecks * 0.17, wet);
	SPECULAR = mix(0.21, 0.57, wet);
	EMISSION = ALBEDO * (0.072 + rim * 0.19 + shine * 1.52);
}

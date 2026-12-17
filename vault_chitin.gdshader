shader_type spatial;
render_mode cull_disabled;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float alarm;
uniform float wound;
uniform float sink;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
	float flex = COLOR.a * COLOR.a;
	float pulse = age * 1.8 + skin.z * 0.075 + skin.x * 0.066;
	float curl = 0.082 * skin.y + pulse;
	VERTEX.x += flex * (5.0 * sin(curl) + 10.0 * alarm * sign(skin.x));
	VERTEX.y += flex * (8.0 * cos(pulse) + 17.0 * alarm - 26.0 * sink);
	VERTEX.z += flex * (6.0 * cos(curl * 1.3) + 14.0 * alarm);
}

void fragment() {
	vec2 uv = vec2(skin.x - 0.35 * skin.z, skin.y + 0.63 * skin.z);
	vec3 mineral = texture(patina, uv * 0.024).rgb;
	vec3 pores = texture(patina, uv * 0.18 + 0.092 * mineral.rg).rgb;
	float seam = sin(2.4 * skin.z + 1.2 * skin.y + 5.2 * mineral.g + 0.75 * pores.r);
	float flake = smoothstep(0.39, 0.64, mineral.b * 0.55 + pores.g * 0.74);
	float relief = 0.095 * pores.g + 0.072 * flake + 0.037 * seam;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - slope);
	float glint = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float gill = smoothstep(0.19, 0.36, COLOR.g - COLOR.r);
	float wave = 0.64 + 0.29 * sin(0.43 * skin.x + 0.17 * skin.y + age * 2.8);
	vec3 signal_light = mix(vec3(0.04, 0.71, 0.59), vec3(1.0, 0.17, 0.04), alarm);
	vec3 glaze = vec3(0.075, 0.18, 0.23) * glint * (0.25 + mineral.b + flake);
	glaze += vec3(1.0, 0.25, 0.07) * (wound * 0.19 + alarm * glint * 0.44);
	glaze += signal_light * gill * (wave + alarm);
	ALBEDO = COLOR.rgb * (0.28 + 0.86 * mineral.g + 0.3 * pores.r + 0.21 * seam + 0.26 * flake);
	ROUGHNESS = 0.16 + 0.27 * pores.b + 0.18 * flake;
	SPECULAR = 0.59;
	EMISSION = glaze * (1.0 - sink);
}

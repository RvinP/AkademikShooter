shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float gape;
uniform float wound;
uniform bool rigid = false;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
	if (!rigid) {
		float jaw = smoothstep(5.0, 17.0, skin.z) * (1.0 - smoothstep(12.0, 16.0, abs(skin.y)));
		jaw *= (1.0 - smoothstep(8.0, 17.0, abs(skin.x))) * clamp(skin.y / 5.0, -1.0, 1.0);
		VERTEX.y -= 8.0 * (1.0 - gape) * jaw;
		VERTEX.z += 1.5 * gape * jaw;
		float drift = age * 1.13 + 0.21 * skin.y + 0.16 * skin.x;
		float flex = COLOR.a * COLOR.a;
		VERTEX.xz += flex * vec2(3.2 * sin(drift), 2.8 * cos(drift * 1.3));
		VERTEX.y += flex * sin(1.7 * age + skin.z * 0.16) * 3.7;
		VERTEX.x += smoothstep(26.0, 41.0, abs(skin.x)) * sin(age + skin.y * 0.1) * 3.5;
	}
}

void fragment() {
	vec2 uv = vec2(skin.x - 0.67 * skin.z, skin.y + 0.42 * skin.z);
	float patches = texture(grain, uv * 0.01).r;
	float grainy = texture(grain, uv * vec2(0.068, 0.023) + 0.056 * patches).r;
	float pores = texture(grain, uv * 0.19).r;
	float fold = sin(4.4 * skin.z + 0.55 * skin.y + 12.0 * patches + 3.0 * grainy);
	float scars = smoothstep(0.67, 0.79, grainy + 0.14 * pores);
	float relief = 0.14 * grainy + 0.055 * pores + 0.03 * fold - 0.026 * scars;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - slope);
	float glint = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	float sucker = smoothstep(0.2, 0.44, COLOR.r - COLOR.g);
	float gill = smoothstep(0.16, 0.4, COLOR.g - COLOR.r);
	float pulse = 0.65 + 0.29 * sin(age * 2.4 + skin.z * 0.42) + 0.56 * gape;
	ALBEDO = COLOR.rgb * (0.25 + 0.85 * patches + 0.43 * grainy + 0.13 * fold + 0.42 * scars);
	ROUGHNESS = 0.15 + 0.32 * pores;
	SPECULAR = 0.56;
	EMISSION = vec3(0.086, 0.17, 0.18) * glint * (0.4 + grainy);
	EMISSION += vec3(0.08, 0.46, 0.39) * gill * pulse;
	EMISSION += vec3(1.0, 0.23, 0.055) * (sucker * pulse + wound * (0.16 + scars * 0.52));
}

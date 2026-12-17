shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float age;
varying vec3 local;

void vertex() {
	local = VERTEX;
	if (COLOR.a > 0.4 && COLOR.a < 0.6) {
		float wave = 17.0 * age + 3.2 * local.z + 4.1 * local.x;
		VERTEX.xy += vec2(0.19 * cos(wave), 0.28 * sin(wave + local.y)) * UV.y;
	}
}

void fragment() {
	float fleck = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	float apparition = smoothstep(0.0, 0.16, age) * (1.0 - smoothstep(2.63, 2.9, age));
	if (fleck > apparition * smoothstep(0.18, 1.16, length(VERTEX))) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	float rim = 1.0 - max(0.0, dot(n, VIEW));
	vec3 key = vec3(-0.45, 0.8, 0.39);
	float shine = max(0.0, dot(n, normalize(key + VIEW)));
	float streak = sin(local.z * 13.0 + age * 23.0 + local.y * 19.0);
	vec3 flame = vec3(1.0, 0.59, 0.16);
	vec3 color = COLOR.rgb * (0.62 + 0.4 * dot(n, key));
	if (COLOR.a > 0.88) {
		color += vec3(1.0, 0.86, 0.58) * (1.7 * pow(shine, 18.0) + 0.18 * pow(shine, 4.0));
		color += flame * 0.48 * rim * rim;
	} else if (COLOR.a > 0.64) {
		color = vec3(1.65, 1.29, 0.76) + flame * (0.46 * streak - rim);
	} else if (COLOR.a > 0.4) {
		if (fleck < UV.y * UV.y * (0.78 + 0.22 * streak)) {
			discard;
		}
		color += flame * (0.3 + 0.26 * streak + rim * rim) * UV.y;
	} else {
		color += vec3(0.92, 0.77, 0.61) * (0.36 * pow(shine, 9.0) + rim * rim * (0.86 + 0.19 * streak));
	}
	ALBEDO = color + flame * (1.0 - apparition);
}

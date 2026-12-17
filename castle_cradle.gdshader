shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 furnace;
uniform float beat;
varying vec3 local;
varying vec3 to_heart;

void vertex() {
	local = VERTEX;
	to_heart = mat3(VIEW_MATRIX) * (furnace - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec2 uv = vec2(local.x + local.z * 0.43, local.y - local.z * 0.78);
	vec3 marbling = texture(grain, uv * 0.043).rgb;
	float fiber = texture(grain, UV * vec2(0.52, 1.0) + marbling.r * 0.055).r;
	float pores = texture(grain, vec2(local.z - local.x, local.y) * 0.23).b;
	float fissure = 1.0 - smoothstep(0.19, 0.39, fiber * 0.64 + marbling.g * 0.36);
	float height = 0.14 * fiber + 0.052 * pores - 0.19 * fissure;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(height) * a + dFdy(height) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - slope * (1.0 - step(0.9, COLOR.a)));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (COLOR.a > 0.9) {
		ALBEDO = vec3(0.16, 0.0, 0.0);
		EMISSION = vec3(2.4, 0.23, 0.065) + vec3(0.0, 0.75, 0.38) * pow(facing, 4.0);
		ROUGHNESS = 0.19;
	} else if (COLOR.a > 0.65) {
		float lava = smoothstep(0.28, 0.73, marbling.r * 0.67 + fiber * 0.33 + 0.14 * beat);
		ALBEDO = vec3(0.23, 0.004, 0.0);
		EMISSION = mix(vec3(0.46, 0.0, 0.012), vec3(2.1, 0.34, 0.038), lava * facing);
		EMISSION *= (1.1 + beat * 0.54) * (1.0 - fissure * 0.67);
		ROUGHNESS = 0.38;
	} else {
		float bone = step(0.4, COLOR.a);
		float wet = step(0.1, COLOR.a) - bone;
		float clot = smoothstep(0.53, 0.76, marbling.g * 0.78 + pores * 0.22);
		vec3 skin = COLOR.rgb * mix(vec3(1.0), vec3(0.76, 0.24, 0.29), clot);
		skin *= 0.38 + 0.76 * fiber + 0.51 * pores - 0.33 * fissure;
		ALBEDO = OUTPUT_IS_SRGB ? skin : skin * skin;
		ROUGHNESS = 0.42 + bone * 0.23 - wet * 0.16 + 0.18 * (pores - clot);
		SPECULAR = 0.29 + wet * 0.15;
		float rim = pow(1.0 - facing, 3.0);
		float reach = 1.0 - smoothstep(7.0, 26.0, length(to_heart));
		float glow = reach * (0.36 + 0.64 * max(dot(NORMAL, normalize(to_heart)), 0.0));
		EMISSION = skin * 0.17 + vec3(0.093, 0.106, 0.17) * rim;
		EMISSION += vec3(0.75, 0.054, 0.015) * glow * (0.68 + beat * 0.58);
	}
}

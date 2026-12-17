shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D fleece : repeat_enable, filter_linear_mipmap;

float noise_at(vec2 p) {
	return texture(fleece, p).r - 0.5;
}

vec3 iris(vec2 p) {
	float r = length(p);
	float angle = atan(p.y, p.x) / TAU;
	vec2 uv = vec2(angle * 4.0, r * 0.19);
	float threads = noise_at(uv) + 0.64 * noise_at(uv * vec2(3.0, 1.8));
	float pupil = 0.415 + 0.029 * sin(TIME * 1.4);
	float ring = r - pupil + threads * 0.11;
	float heat = 1.0 - smoothstep(0.0, 0.52, ring);
	vec3 fire = mix(vec3(0.79, 0.035, 0.026), vec3(1.7, 0.12, 0.045), heat);
	fire *= 0.87 + threads * 1.74 + 0.15 * sin(89.0 * r + threads * 8.0);
	fire += vec3(1.0, 0.23, 0.12) * exp(-26.0 * abs(ring - 0.068));
	fire *= 1.0 - smoothstep(0.81, 1.0, r + threads * 0.11);
	vec3 color = mix(vec3(0.021, 0.002, 0.042), fire, smoothstep(pupil, pupil + 0.036, r));
	float glint = length((p - vec2(-0.31, 0.36)) * vec2(0.83, 1.1));
	float spark = length(p - vec2(-0.09, 0.47));
	color += vec3(1.0, 0.91, 0.8) * (1.0 - smoothstep(0.09, 0.14, glint) + 0.52 * exp(-8.0 * glint));
	color += vec3(1.0, 0.85, 0.75) * (1.0 - smoothstep(0.028, 0.06, spark));
	return color;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.5, -1.625);
	float skin = noise_at(p * 0.57) + 0.4 * noise_at(p * 2.3);
	float arch = 1.0 - pow(abs(p.x) * 1.22, 1.65);
	float y = p.y - 0.084 * p.x * p.x - 0.027 * arch;
	float lid = abs(y) - arch * (0.28 + 0.038 * sign(y)) + skin * 0.017 + max(abs(p.x) - 0.82, 0.0);
	vec2 wind = p * vec2(0.64, 0.31) - vec2(0.027, 0.19) * TIME;
	float flame = noise_at(wind + noise_at(wind * 1.5) * 0.105) + 0.48 * noise_at(wind * 3.2);
	float heat = (0.22 + 0.4 * flame + 0.065 * skin - lid) * 4.0;
	heat += smoothstep(0.0, 0.4, y) * (0.64 + flame);
	vec3 color = mix(vec3(0.51, 0.007, 0.084), vec3(1.35, 0.17, 0.025), smoothstep(0.0, 0.56, heat));
	color += vec3(0.66, 0.21, 0.11) * smoothstep(0.58, 1.08, heat);
	float opacity = smoothstep(-0.46, 0.37, heat);
	float fold = lid + 0.041 * skin + 0.012 * sin(p.x * 17.0);
	float ribs = 0.5 + 0.5 * sin(fold * 121.0 + skin * 1.6);
	float crest = pow(ribs, 2.4) * (0.69 + skin);
	vec3 purple = mix(vec3(0.076, 0.014, 0.12), vec3(0.81, 0.43, 1.24), crest);
	purple += vec3(0.98, 0.18, 0.22) * exp(-85.0 * abs(lid - 0.024));
	purple += vec3(0.66, 0.09, 0.12) * smoothstep(0.054, 0.16, fold);
	float socket = 1.0 - smoothstep(0.097, 0.166, fold - 0.035 * flame);
	color = mix(color, purple, socket);
	if (lid < 0.01) {
		vec2 gaze = vec2(0.025 * sin(0.65 * TIME), -0.024 + 0.014 * sin(TIME));
		vec2 lens = (p - gaze) / 0.303;
		float r = length(lens);
		float vein = abs(sin(53.0 * y + 3.0 * p.x + 3.1 * skin + 1.7 * sin(13.0 * p.x)));
		float red = (0.47 + skin * 0.48 + 0.61 * exp(-1.85 * abs(r - 1.0))) * smoothstep(0.0, 0.16, -lid);
		vec3 blood = mix(vec3(0.22, 0.001, 0.05), vec3(1.59, 0.31, 0.28), red);
		blood *= 0.62 + 0.38 * smoothstep(0.0, 0.21, vein);
		vec3 globe = mix(iris(lens), blood, smoothstep(0.97, 1.04, r));
		globe *= 0.52 + 0.48 * smoothstep(0.0, 0.092, -lid);
		globe += vec3(1.0, 0.53, 0.34) * exp(-145.0 * abs(lid + 0.019)) * (0.68 + skin);
		color = mix(color, globe, 1.0 - smoothstep(-0.006, 0.009, lid));
	}
	ALBEDO = color;
	ALPHA = max(socket, opacity) * smoothstep(0.0, 0.1, min(min(UV.x, UV.y), min(1.0 - UV.x, 1.0 - UV.y)));
}

uniform sampler2D mottling : repeat_enable, filter_linear_mipmap;

float noise_at(vec2 uv) {
	return texture(mottling, uv).r - 0.5;
}

vec3 grain_normal(vec3 normal, vec3 point, float relief) {
	vec3 along = cross(dFdy(point), normal);
	vec3 across = cross(normal, dFdx(point));
	float det = dot(dFdx(point), along);
	return normalize(max(abs(det), 0.00000001) * normal - sign(det) * (dFdx(relief) * along + dFdy(relief) * across));
}

vec3 clay(float clan) {
	return mix(vec3(0.61, 0.138, 0.047), vec3(0.69, 0.66, 0.52), clan);
}

vec3 face(vec2 uv, vec3 tint, float seed, float clan, out float relief) {
	vec2 p = uv - vec2(10.5, 0.5);
	vec2 skin = p * vec2(1.52, 1.0) + seed;
	float flush = noise_at(skin * 1.42);
	float wear = noise_at(skin * 5.3);
	float pores = noise_at(skin * 18.9);
	float freckle = smoothstep(0.22, 0.35, wear);
	vec2 socket = (abs(p) - vec2(0.075, 0.0)) * vec2(14.0, 17.0);
	float shade = 1.0 - smoothstep(0.35, 1.25, length(socket));
	float sun = 0.92 + 0.12 * sin(seed * 1.73);
	vec3 skin_tone = tint * (vec3(sun, sun * 0.93, sun * 0.87) + vec3(0.20, 0.38, 0.48) * flush);
	skin_tone *= (1.0 - 0.36 * shade) * (1.0 + 0.19 * wear + 0.28 * pores - 0.26 * freckle);
	float edge = 0.019 * wear + 0.008 * pores + 0.011 * flush;
	float cheek = abs(p.x) - 0.070 + 0.56 * (p.y + 0.07) + edge;
	float daub = 1.0 - smoothstep(0.012, 0.023, abs(cheek));
	daub += 0.77 * (1.0 - smoothstep(0.004, 0.012, abs(cheek - 0.04)));
	daub *= smoothstep(-0.174, -0.10, p.y + edge) * (1.0 - smoothstep(-0.064, -0.043, p.y + edge));
	float stripe = abs(p.x - 0.013 * sin(seed) + 0.05 * p.y) + edge;
	float brow = (1.0 - smoothstep(0.018, 0.028, stripe)) * smoothstep(0.044, 0.089, p.y + edge);
	float paint = clamp(daub + brow * step(0.0, cos(seed)), 0.0, 1.0) * (0.83 - 0.46 * freckle);
	relief = 0.00029 * wear + 0.00013 * pores + 0.00035 * paint;
	return mix(skin_tone, clay(clan) * (0.92 + 0.4 * wear + 0.31 * pores), paint);
}

vec3 eye(vec2 uv, float seed, out vec3 glint) {
	vec2 pupil = (uv - vec2(8.5, 0.5)) * 6.25;
	float radius = length(pupil);
	float pixel = clamp(fwidth(radius) * 0.48, 0.025, 0.4);
	float spokes = noise_at(pupil * 0.49 / max(radius, 0.12));
	vec3 iris = mix(vec3(0.31, 0.175, 0.065), vec3(0.122, 0.227, 0.201), 0.49 + 0.43 * sin(seed));
	iris *= (0.96 + spokes) * smoothstep(0.39 - pixel, 0.50 + pixel, radius);
	iris *= 1.0 - 0.78 * smoothstep(0.72, 0.98, radius);
	vec3 white = vec3(0.70, 0.61, 0.53) * (1.0 - 0.69 * smoothstep(0.91, 2.5, radius));
	float highlight = 1.0 - smoothstep(0.053, 0.16 + pixel, length(pupil - vec2(-0.28, 0.32)));
	glint = vec3(0.89, 0.95, 1.0) * highlight;
	return mix(iris, white, smoothstep(1.0 - pixel, 1.0 + pixel, radius));
}

vec3 hair(vec2 uv, vec3 tint, float seed) {
	float strand = uv.x * 2.6 + 0.13 * sin(4.0 * uv.y + uv.x);
	float fiber = noise_at(vec2(strand, uv.y * 0.25));
	float grey = smoothstep(0.67, 1.02, cos(1.79 * seed + 1.23) + fiber * 0.33);
	vec3 pigment = mix(vec3(0.50, 0.37, 0.31), vec3(1.35, 1.37, 1.39), grey);
	return tint * pigment * (1.0 + 0.84 * fiber);
}

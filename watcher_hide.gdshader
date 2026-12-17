shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float silver = 1.0;
uniform vec3 complexion = vec3(1.0);
uniform float iris = 0.5;
uniform float seed;

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float mottling(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(cell), grain(cell + vec2(1, 0)), f.x),
		mix(grain(cell + vec2(0, 1)), grain(cell + vec2(1)), f.x), f.y);
}

vec3 face(vec2 uv, vec3 tint, vec2 pixel) {
	vec2 skin = vec2(uv.x - 10.5, uv.y) * vec2(536.0, 333.0) + seed;
	float flush = mottling(skin * 0.073) - 0.5;
	float pores = mottling(skin * 1.87) - 0.5;
	float wear = mottling(skin * 0.42);
	float specks = smoothstep(0.79, 0.96, wear);
	float detail = 1.0 / (1.0 + 370.0 * length(pixel));
	vec3 pigment = complexion + vec3(0.21, 0.41, 0.48) * flush;
	return tint * pigment * (0.91 + 0.18 * wear + detail * (pores * 0.46 - 0.44 * specks));
}

vec3 eye(vec2 uv, float pixel) {
	vec2 pupil = (uv - vec2(8.5, 0.5)) * 6.25;
	float radius = length(pupil);
	float blur = clamp(pixel * 2.8, 0.04, 0.37);
	float spokes = grain(floor(54.0 * pupil / max(radius, 0.02)));
	vec3 hue = mix(vec3(0.24, 0.139, 0.062), vec3(0.128, 0.219, 0.233), iris);
	hue *= (0.78 + spokes * 0.4) * smoothstep(0.41 - blur, 0.53 + blur, radius);
	hue *= 1.0 - 0.72 * smoothstep(0.73, 1.0, radius);
	vec3 sclera = vec3(0.53, 0.45, 0.39) * (1.0 - 0.68 * smoothstep(1.0, 2.3, radius));
	return mix(hue, sclera, smoothstep(1.0 - blur, 1.0 + blur, radius));
}

void fragment() {
	vec3 tint = OUTPUT_IS_SRGB ? sqrt(COLOR.rgb) : COLOR.rgb;
	vec2 pixel = fwidth(UV);
	if (UV.x > 9.5) {
		ALBEDO = face(UV, tint, pixel);
		float bounce = max(0.0, dot(NORMAL, vec3(-0.54, 0.67, 0.51)));
		EMISSION = ALBEDO * vec3(0.46, 0.41, 0.36) * bounce;
		ROUGHNESS = 0.68;
		SPECULAR = 0.26;
	} else if (UV.x > 7.0) {
		ALBEDO = eye(UV, pixel.x);
		float catchlight = 1.0 - smoothstep(0.009, 0.024 + pixel.x * 0.45, length(UV - vec2(8.455, 0.545)));
		EMISSION = ALBEDO * 0.19 + vec3(0.78, 0.88, 0.92) * catchlight;
		ROUGHNESS = 0.19;
		SPECULAR = 0.56;
	} else {
		if (UV.x > 3.0) {
			float strand = UV.x * 23.0 + 1.6 * sin(4.0 * UV.y + UV.x);
			float fiber = mottling(vec2(strand, UV.y * 1.9));
			if (UV.x > 5.2) {
				tint *= mix(vec3(0.33, 0.23, 0.18), vec3(1.13, 1.22, 1.34), smoothstep(0.75, 1.32, silver));
			}
			tint *= silver * (1.0 + (fiber - 0.5) * 1.16 / (1.0 + 15.0 * pixel.x));
			EMISSION = tint * (0.09 + 0.37 * pow(1.0 - abs(dot(VIEW, NORMAL)), 3.0));
		} else {
			vec2 skin = UV * vec2(2400.0, 960.0);
			float wear = mottling(skin * 0.042) * 0.47 + mottling(skin * 0.25) * 0.33;
			float grit = (grain(floor(skin)) - 0.5) / (1.0 + 850.0 * pixel.y);
			tint *= 0.6 + wear + grit * 0.59;
		}
		ALBEDO = tint;
		ROUGHNESS = 0.91;
		SPECULAR = 0.19;
	}
}

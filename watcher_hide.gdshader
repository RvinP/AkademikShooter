shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://hunter_skin.gdshaderinc"

uniform float seed;
uniform float clan;
uniform float crop;

void vertex() {
	if (UV.x > 5.2 && UV.x < 7.0 && COLOR.a < crop) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 tint = OUTPUT_IS_SRGB ? sqrt(COLOR.rgb) : COLOR.rgb;
	float rim = pow(1.0 - clamp(abs(dot(VIEW, NORMAL)), 0.0, 1.0), 3.0);
	if (UV.x > 9.5) {
		float relief;
		ALBEDO = face(UV, tint, seed, clan, crop, relief);
		NORMAL = grain_normal(NORMAL, VERTEX, relief);
		float bounce = max(0.0, dot(NORMAL, vec3(-0.54, 0.67, 0.51)));
		EMISSION = ALBEDO * (vec3(0.21, 0.19, 0.17) * bounce + 0.045);
		ROUGHNESS = 0.49 + 0.16 * noise_at(UV * 12.0);
		SPECULAR = 0.37;
	} else if (UV.x > 7.0) {
		vec3 glint;
		ALBEDO = eye(UV, seed, glint);
		EMISSION = ALBEDO * 0.35 + glint;
		ROUGHNESS = 0.13;
		SPECULAR = 0.61;
	} else if (UV.x > 3.0) {
		if (UV.x > 5.2) {
			tint = hair(UV, tint, seed);
		} else {
			float fiber = noise_at(vec2(1.7 * UV.x, 0.21 * UV.y));
			tint *= vec3(0.86, 0.76, 0.68) * (1.0 + 1.1 * fiber + 0.14 * cos(seed));
		}
		ALBEDO = tint;
		EMISSION = tint * (0.07 + 0.45 * rim);
		ROUGHNESS = 0.79;
		SPECULAR = 0.22;
	} else {
		vec2 leather = vec2(UV.x * 2.4, UV.y) + seed;
		float stain = noise_at(leather * 1.77);
		float grain = noise_at(leather * vec2(11.9, 5.2));
		float grit = noise_at(leather * 34.0);
		float dust = 1.0 - smoothstep(0.22, 0.83, UV.y + 0.21 * stain);
		float belt = 1.0 - smoothstep(0.016, 0.043, abs(UV.y - 1.026 + 0.012 * grain));
		tint = mix(tint, clay(clan), 0.51 * belt);
		tint *= 0.77 + 0.49 * stain + 0.56 * grain + 0.43 * grit;
		ALBEDO = mix(tint, vec3(0.23, 0.165, 0.118), dust * (0.39 + 0.55 * stain));
		NORMAL = grain_normal(NORMAL, VERTEX, grain * 0.002 + grit * 0.0007);
		EMISSION = ALBEDO * (0.07 + 0.16 * rim);
		ROUGHNESS = 0.84 - 0.13 * grain;
		SPECULAR = 0.19;
	}
}

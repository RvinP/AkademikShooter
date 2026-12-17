shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool lake = false;
varying vec3 world;

void vertex() {
	if (lake) {
		float swell = sin(VERTEX.x * 0.46 + VERTEX.z * 0.81 + TIME * 1.24);
		VERTEX.y += swell * 0.017 * smoothstep(0.0, 3.0, UV.y);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec3 mud = texture(patina, p * 0.024).rgb - vec3(0.49, 0.34, 0.45);
	vec3 seam = texture(patina, p.yx * 0.12 + mud.rb * 0.08).rgb - vec3(0.49, 0.34, 0.45);
	vec3 chip = texture(patina, p * 0.73 + seam.br * 0.017).rgb - vec3(0.49, 0.34, 0.45);
	float bed = mud.r + seam.r * 0.32 + chip.r * 0.09;
	float path = 1.0 - smoothstep(1.35, 2.28, abs(UV.x) + 1.5 * bed);
	float level = lake ? UV.y + seam.r * 0.59 : -bed - 0.142 - 0.28 * path;
	float wet = smoothstep(-0.009, 0.009, level);
	float depth = lake ? smoothstep(0.0, 18.0, UV.y) : smoothstep(0.0, 0.14, level);
	float rim = 1.0 - smoothstep(0.0, lake ? 0.17 : 0.019, abs(level));
	float shade = lake ? 1.0 : 1.0 - UV.y * 0.77;
	vec2 current = vec2(TIME * 0.012, -TIME * 0.008);
	vec2 ripple = texture(patina, p * vec2(0.071, 0.213) + current + mud.br * 0.16).rb - vec2(0.49, 0.45);
	float wave = sin(6.7 * p.y + p.x * 1.48 + 11.0 * ripple.r + TIME * 1.67);
	wave *= 1.0 - smoothstep(0.09, 0.78, length(fwidth(p)));
	float height = mud.r * 0.055 + seam.r * 0.034 + chip.r * 0.012 + rim * 0.004;
	height = mix(height, ripple.g * 0.009 + wave * 0.003, wet);
	vec3 r = cross(dFdy(VERTEX), NORMAL);
	vec3 s = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r);
	NORMAL = normalize(NORMAL - (dFdx(height) * r + dFdy(height) * s) * sign(det) / max(abs(det), 0.000001));
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 stone = mix(vec3(0.16, 0.16, 0.19), vec3(0.38, 0.32, 0.27), step(0.0, bed) * 0.31 + path * 0.68);
	stone *= 0.95 + seam.r + chip.g + chip.r;
	vec3 mineral = mix(vec3(0.025, 0.61, 0.55), vec3(0.12, 0.36, 0.83), smoothstep(-0.13, 0.18, mud.b + depth * 0.14));
	float glint = smoothstep(0.15, 0.36, ripple.g + 0.28 * wave) * (0.17 + fresnel);
	float bloom = 0.32 + 0.14 * sin(TIME * 0.69 + p.x * 0.21 + p.y * 0.32) + ripple.r;
	ALBEDO = mix(stone, vec3(0.026, 0.117, 0.14), wet) * shade;
	ROUGHNESS = mix(0.79, 0.16, wet);
	EMISSION = mineral * (rim * 0.46 + wet * (bloom * (1.0 - 0.78 * depth) + glint + fresnel * 0.29)) * shade;
}

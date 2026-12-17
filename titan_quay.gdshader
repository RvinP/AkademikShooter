shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool water;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float noise_at(vec2 point) {
	return texture(patina, point).r - 0.5;
}

float line(float d, float width, float aa) {
	return 1.0 - smoothstep(width - aa, width + aa, abs(d));
}

void fragment() {
	if (water) {
		vec2 swell = p * vec2(0.013, 0.065);
		vec2 chop = vec2(noise_at(swell + TIME * 0.008), noise_at(swell.yx * 1.6 - TIME * 0.012));
		NORMAL_MAP = vec3(0.5 + chop * vec2(0.24, 0.36), 1.0);
		ALBEDO = vec3(0.035, 0.104, 0.121) + chop.x * 0.06;
		ROUGHNESS = 0.17;
		METALLIC = 0.42;
	} else {
		float aa = min(length(fwidth(p)) * 0.45, 0.38);
		float stain = noise_at(p * 0.009);
		float grit = noise_at(p * 0.14);
		float chip = noise_at(p * 0.69);
		float wear = grit + 0.46 * chip;
		vec2 seam = abs(mod(p + 3.0 + wear * 0.038, 6.0) - 3.0);
		float joint = line(min(seam.x, seam.y), 0.022, aa);
		float fissure = line(noise_at(p * 0.022) + grit * 0.19, 0.011, aa * 0.26);
		float cracks = fissure * smoothstep(0.02, 0.19, stain + wear * 0.36);
		vec3 deck = mix(vec3(0.24, 0.27, 0.28), vec3(0.55, 0.48, 0.40), 0.5 + stain * 2.3);
		deck += 0.30 * wear + 0.22 * chip;
		deck *= 1.0 - 0.64 * max(joint, cracks);

		vec2 cell = floor((p + 9.0) / 18.0);
		vec2 jitter = vec2(textureLod(patina, cell * 0.31, 0.0).r, textureLod(patina, cell * 0.73, 0.0).r) - 0.5;
		vec2 offset = p - cell * 18.0 - clamp(jitter * 19.0, vec2(-4.1), vec2(4.1));
		float radius = length(offset) + 2.2 * wear + 3.4 * stain;
		float scorch = 1.0 - smoothstep(0.45, 4.1, radius - 4.0 * jitter.x);
		deck *= 1.0 - scorch * 0.82;

		float edge = 54.0 - max(abs(p.x), abs(p.y));
		float track = min(abs(abs(p.x) - 6.0), abs(abs(p.x) - 31.0));
		float stripe = line(edge - 1.5, 0.45, aa);
		float hatch = smoothstep(-0.2, 0.2, sin((p.x + p.y) * 5.0));
		float lane = line(track - 1.44, 0.09, aa);
		vec3 paint = mix(vec3(0.08), vec3(0.92, 0.62, 0.21), max(hatch, lane));
		deck = mix(deck, paint, max(lane, stripe) * smoothstep(-0.14, 0.12, wear - scorch));
		float gauge = track - 0.72;
		float bed = line(gauge, 0.17, aa);
		float rail = line(gauge, 0.052, aa);
		float plate = line(gauge, 0.27, aa) * line(mod(p.y + 0.36, 0.72) - 0.36, 0.105, aa);
		deck = mix(deck, vec3(0.25, 0.14, 0.09) + wear * 0.3, plate);
		deck = mix(deck, vec3(0.075, 0.06, 0.055), bed);
		deck = mix(deck, vec3(0.6, 0.56, 0.5) + grit * 0.5, rail);

		float wet = smoothstep(0.11, 0.155, noise_at(p * 0.014 + 0.62) + wear * 0.21 - 0.07 * (rail + scorch));
		float gloss = max(rail, wet);
		ALBEDO = max(deck, vec3(0.04)) * (1.0 - wet * 0.55) * mix(0.42, 1.0, smoothstep(0.0, 3.6, edge));
		METALLIC = 0.68 * rail + 0.18 * wet;
		ROUGHNESS = mix(0.84 + grit * 0.25, 0.12, gloss);
		NORMAL_MAP = vec3(0.5 + vec2(grit, chip) * mix(0.29, 0.035, gloss), 1.0);
	}
}

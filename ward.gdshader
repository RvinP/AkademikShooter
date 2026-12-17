shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float voltage = 1.0;
varying vec3 world;
varying float vertical;

void vertex() {
	if (UV2.x == 9.0) {
		VERTEX.z += UV2.y * UV2.y * sin(TIME * 1.3 + VERTEX.x * 2.5) * 0.036;
	} else if (UV2.x == 10.0 || UV2.x == 13.0) {
		float beat = sin(TIME * 3.2 - UV2.y * 5.0 + VERTEX.y);
		VERTEX += NORMAL * (0.008 + 0.005 * sin(TIME * 6.4)) * beat * (1.0 - UV2.y);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = MODEL_NORMAL_MATRIX * NORMAL;
	vertical = n.y;
	vec3 face = abs(n);
	UV = face.y > 0.7 ? world.xz : (face.x > face.z ? world.zy : world.xy);
}

float noise_at(vec2 p) {
	return texture(grain, p / 256.0).r - 0.5;
}

float joint(vec2 p, float width) {
	vec2 d = abs(fract(p + 0.5) - 0.5);
	vec2 aa = fwidth(p) * 0.55 + 0.0001;
	vec2 edge = 1.0 - smoothstep(vec2(width) - aa, vec2(width) + aa, d);
	return max(edge.x, edge.y) * (1.0 - smoothstep(0.06, 0.45, max(aa.x, aa.y)));
}

float spatter(vec2 uv, float fleck, float grit) {
	float drops = noise_at(uv * 16.0 + 51.0) + fleck * 0.34 + grit * 0.22;
	return smoothstep(0.39, 0.46, drops);
}

float drag_trail(vec2 p, float stain, float fleck, float grit) {
	float diagonal = p.x + p.y - 14.5;
	float bend = 0.5 * (diagonal + sqrt(diagonal * diagonal + 1.36));
	float across = p.x + 0.95 - bend + 0.16 * sin(1.7 * diagonal);
	float span = smoothstep(1.0, 5.9, p.y) * (1.0 - smoothstep(15.7, 16.23, p.y));
	span *= 1.0 - smoothstep(3.0, 4.3, p.x);
	float drag = noise_at(vec2(across * 69.0, (p.y + p.x) * 1.9));
	float track = abs(across + stain * 0.08) - 0.31 * span - drag * 0.28;
	float smear = 1.0 - smoothstep(-0.02, 0.1, track + fleck * 0.14);
	float spray = spatter(p, fleck, grit) * (1.0 - smoothstep(0.15, 0.94, track));
	return max(smear * (0.86 + drag * 0.39), spray) * span;
}

float palm_print(vec2 p) {
	p.x -= p.y * 0.17;
	float palm = length(p * vec2(1.16, 1.0)) - 0.073;
	vec2 thumb = p - vec2(0.073, -0.024);
	thumb.x += thumb.y * 0.68;
	float tip = length(thumb * vec2(2.94, 1.0)) - 0.056;
	float finger = clamp(floor(p.x * 26.0 + 2.0), 0.0, 3.0) - 1.5;
	float height = 0.078 - 0.012 * abs(finger - 0.44);
	vec2 digit = vec2(p.x - finger * (0.033 - p.y * 0.082), p.y + height + 0.033);
	float knuckle = length(digit * vec2(4.4, 1.0)) - height;
	return min(palm, min(tip, knuckle));
}

vec3 reflection(vec3 ray, float ripples) {
	vec2 at = world.xz + ray.xz * (3.85 / max(ray.y, 0.07)) + ripples * vec2(0.35, 1.5);
	float strip = 1.0 - smoothstep(0.83, 1.61, abs(at.x));
	float cold = 1.0 - smoothstep(0.04, 0.91, abs(at.y - 16.0));
	float red = 1.0 - smoothstep(0.1, 1.71, abs(at.y - 8.0));
	return strip * (cold * vec3(0.27, 0.38, 0.45) + red * voltage * vec3(0.54, 0.037, 0.013));
}

void fragment() {
	int kind = int(UV2.x + 0.5);
	vec3 c = COLOR.rgb;
	float grit = noise_at(UV * 290.0);
	float fleck = noise_at(UV * 46.0);
	float stain = noise_at(UV * 0.67) + noise_at(UV * 2.8) * 0.58 + noise_at(UV * 13.0) * 0.27;
	float rough = 0.77;
	float blood = 0.0;
	float gloss = 0.0;
	c *= 1.0 + 0.22 * grit + 0.13 * fleck;
	if (kind == 1) {
		float runoff = noise_at(UV * vec2(21.0, 0.95)) + noise_at(UV * vec2(89.0, 3.2)) * 0.43;
		float height = world.y;
		if (abs(world.x) > 29.5 && abs(world.x) < 42.5 && world.z >= 13.0 && height > 4.81) {
			height -= 4.8;
		}
		float damp = 1.0 - smoothstep(0.0, 0.84, height - runoff * 0.16 + stain * 0.49);
		float chips = stain + fleck * 0.3 + grit * 0.16 + damp * 0.24;
		float edge = smoothstep(0.305, 0.35, chips);
		float peel = smoothstep(0.34, 0.37, chips);
		c *= 0.94 + 0.27 * stain - 0.34 * damp + 0.16 * runoff - 0.35 * edge;
		vec3 plaster = mix(vec3(0.49, 0.423, 0.354), vec3(0.32, 0.136, 0.073), smoothstep(0.3, 0.52, chips + runoff * 0.46));
		c = mix(c, plaster * (0.92 + fleck * 0.6 + grit * 0.4 - 0.46 * damp), peel);
		if (abs(vertical) < 0.15 && height < 4.7) {
			float mark = height + 0.19 * stain;
			float rust = smoothstep(0.13, 0.39, runoff + stain * 0.6);
			float rail = 1.0 - smoothstep(0.01, 0.53, abs(mark - 1.28) + min(0.0, runoff));
			c = mix(c, vec3(0.40, 0.155, 0.063) * (1.0 + fleck), rust * rail * 0.85);
			float impact = noise_at(UV * vec2(0.63, 1.04) + world.xz * 0.34 + 70.0);
			float hit = impact * 0.98 + stain * 0.33 - abs(mark - 1.46) * 0.17;
			float drip = noise_at(vec2(UV.x * 67.0, UV.y * 0.53));
			float rivulet = max(drip - 0.17, 0.0) * (1.0 - smoothstep(1.1, 2.16, mark));
			blood = smoothstep(0.242, 0.294, hit + rivulet * 0.81 + fleck * 0.18 + grit * 0.06);
			blood = max(blood, spatter(UV, fleck, grit) * smoothstep(-0.01, 0.17, hit));
		}
		c *= (0.54 + 0.46 * smoothstep(0.0, 0.37, height)) * (1.0 - 0.37 * smoothstep(3.55, 4.8, height));
		rough = mix(height < 1.37 ? 0.67 : 0.86, 0.98, peel);
		if (vertical < -0.99 && height >= 3.3 && height <= 4.81) {
			c *= 1.0 - 0.52 * joint(world.xz / vec2(1.2, 0.6), 0.009);
		}
	} else if (kind == 2 || kind == 8) {
		vec2 grid = UV * 2.0;
		if (kind == 8) {
			grid = UV / vec2(0.84, 0.14);
			grid.x += floor(grid.y) * 0.37;
			c *= 1.0 + noise_at(UV * vec2(3.0, 130.0)) * 0.35;
		} else if (world.z > -22.0 || abs(world.x) > 18.0) {
			float walk = min(abs(world.z), min(abs(world.x), abs(abs(world.x) - 36.0)));
			float stripe = abs(walk - 1.52);
			c *= 1.0 - 0.35 * smoothstep(2.27, 2.92, walk) * (1.0 - smoothstep(2.92, 3.48, walk));
			c = mix(c, vec3(0.225, 0.36, 0.34), 0.52 * smoothstep(1.61, 1.64, walk));
			c = mix(c, vec3(0.78, 0.56, 0.29), 1.0 - smoothstep(0.018, 0.038, stripe + fleck * 0.024));
		}
		float tile = textureLod(grain, (floor(grid) + 0.5) / 256.0, 0.0).r;
		float seam = joint(grid, 0.005);
		float leak = stain + 0.17 * fleck + 0.06 * grit;
		float wet = smoothstep(0.13, 0.19, leak);
		if (vertical > 0.9) {
			float pool = noise_at(world.xz * 0.31 + 83.0) + 0.52 * stain + fleck * 0.13;
			blood = smoothstep(0.42, 0.465, pool) * 0.93;
			blood = max(blood, spatter(UV, fleck, grit) * smoothstep(0.1, 0.33, pool));
			if (world.z > 1.0 && world.z < 17.0 && abs(world.x) < 4.4) {
				blood = max(blood, drag_trail(world.xz, stain, fleck, grit));
			}
			blood *= 1.0 - seam * 0.43;
			gloss = wet * 0.48;
		}
		c *= (0.84 + tile * 0.22 + grit * 0.38 + fleck * 0.29 - stain * 0.16) * (1.0 - seam * 0.42 - wet * 0.26);
		rough = mix(0.43 + tile * 0.08 + seam * 0.23, 0.12, wet);
		SPECULAR = mix(0.28, 0.72, wet);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(fleck, 0.0, grit, 0.0)).xyz * mix(0.065, 0.012, wet));
	} else if (kind == 3) {
		c *= 0.91 + 0.42 * noise_at((UV + stain * 0.012) * vec2(4.0, 180.0)) + 0.31 * stain;
		rough = 0.55;
	} else if (kind == 4 || kind == 9 || kind == 14) {
		vec2 weave = UV * 104.0;
		vec2 fibers = sin(weave * 6.28318) * (1.0 - smoothstep(vec2(0.18), vec2(0.49), fwidth(weave)));
		c *= 0.91 + 0.41 * stain + 0.35 * grit + 0.082 * (fibers.x + fibers.y);
		rough = 0.98;
		if (kind != 4) {
			vec2 local = vec2(COLOR.a, UV2.y);
			float wick = noise_at(UV * vec2(43.0, 2.5));
			float soaked;
			if (kind == 9) {
				float hem = local.y + wick * 0.26 + stain * 0.27;
				soaked = max(hem - 0.7, 0.22 - length((local - vec2(0.39, 0.54)) * vec2(1.0, 0.84)) + wick * 0.15);
				c *= 1.0 - 0.35 * smoothstep(0.975, 0.988, abs(local.x * 2.0 - 1.0));
			} else {
				float torso = length((local - vec2(0.66, 0.53)) * vec2(1.25, 0.56));
				float head = length((local - vec2(0.89, 0.43)) * vec2(1.44, 0.76));
				soaked = max(0.18 - torso, 0.113 - head) + wick * 0.066;
			}
			float dye = soaked + stain * 0.21 + fleck * 0.086;
			c = mix(c, vec3(0.49, 0.16, 0.096), smoothstep(-0.09, 0.018, dye));
			blood = max(smoothstep(-0.025, 0.035, dye), spatter(UV, fleck, grit)) * 0.93;
			if (kind == 9 && world.z > 14.0) {
				float hand = palm_print(local - vec2(0.69, 0.35)) + grit * 0.009 + fleck * 0.007;
				blood = max(blood, 1.0 - smoothstep(-0.004, 0.004, hand));
			}
		}
	} else if (kind == 5) {
		float pitting = stain + fleck * 0.49 + grit * 0.17;
		float rust = smoothstep(0.13, 0.27, pitting);
		float scuff = noise_at(UV * vec2(6.0, 171.0));
		c *= 0.92 + scuff * 0.34;
		c = mix(c, mix(vec3(0.54, 0.26, 0.11), vec3(0.28, 0.103, 0.064), smoothstep(0.28, 0.47, pitting)), rust);
		METALLIC = 0.58 - rust * 0.51;
		rough = 0.34 + rust * 0.46 + fleck * 0.17;
	} else if (kind == 6 || kind == 11) {
		EMISSION = c * (kind == 11 ? 1.58 * voltage : 0.93 + 0.21 * stain);
		c = vec3(0.0);
	} else if (kind == 7) {
		vec2 lattice = vec2(UV.x + UV.y, UV.x - UV.y) * 12.0;
		float drip = noise_at(UV * vec2(52.0, 2.0));
		float wire = joint(lattice, 0.021);
		c *= 0.34;
		blood = smoothstep(0.24, 0.34, stain + 0.39 * drip - (world.y - 1.54) * 0.16);
		EMISSION = COLOR.rgb * (0.32 + 0.23 * stain + 0.1 * drip) * (1.0 - 0.85 * wire) * (1.0 - blood);
		rough = 0.19 + 0.11 * drip;
	} else if (kind == 10 || kind == 13) {
		float pulse = 0.5 + 0.5 * sin(TIME * 3.2 - UV2.y * 5.0 + world.y);
		float strands = noise_at((UV + stain * 0.044) * vec2(77.0, 6.0));
		float vessel = 1.0 - smoothstep(0.005, 0.056, abs(stain + strands * 0.1));
		c *= 0.95 + 0.62 * strands + 0.22 * pulse;
		c = mix(c, vec3(0.235, 0.03, 0.061), vessel * 0.63);
		float shell = 0.0;
		if (kind == 13) {
			c *= 0.11 + 0.95 * smoothstep(0.03, 0.27, UV2.y);
			shell = smoothstep(0.78, 0.85, UV2.y + fleck * 0.19);
			c = mix(c, vec3(0.56, 0.47, 0.36) * (0.84 + fleck + grit * 0.56), shell);
		}
		rough = mix(0.19 + fleck * 0.12, 0.95, shell);
		SPECULAR = 0.76 - shell * 0.55;
		EMISSION = c * vec3(0.2, 0.054, 0.053) * (0.6 + pulse * 0.58) * (1.0 - shell);
		NORMAL = normalize(NORMAL + vec3(strands, fleck, grit) * 0.13);
	} else if (kind == 12) {
		blood = 1.0;
	}
	if (blood > 0.0) {
		float fresh = smoothstep(-0.29, 0.29, fleck * 0.29 - stain - 0.18 * UV2.y);
		vec3 clot = mix(vec3(0.276, 0.026, 0.018), vec3(0.64, 0.031, 0.042), fresh);
		c = mix(c, clot * (0.91 + fleck * 0.22), blood);
		EMISSION += clot * vec3(0.137, 0.035, 0.024) * blood;
		float liquid = kind == 9 || kind == 14 ? 0.34 : 1.0;
		rough = mix(rough, 0.23 - fresh * 0.125, blood * liquid);
		SPECULAR = mix(0.39, 0.76, blood * liquid);
		gloss = max(gloss, blood);
	}
	if (gloss > 0.0 && world.y < 0.02 && abs(world.x) < 3.3 && world.z > 7.0 && world.z < 21.0) {
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		EMISSION += reflection(ray, fleck + stain * 0.35) * gloss;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}

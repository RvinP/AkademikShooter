shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying float vertical;

void vertex() {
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

void fragment() {
	int kind = int(UV2.x + 0.5);
	vec3 c = COLOR.rgb;
	float grit = noise_at(UV * 290.0);
	float fleck = noise_at(UV * 46.0);
	float stain = noise_at(UV * 0.67) + noise_at(UV * 2.8) * 0.58 + noise_at(UV * 13.0) * 0.27;
	float rough = 0.77;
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
		c = mix(c, vec3(0.49, 0.445, 0.368) * (0.92 + fleck * 0.6 + grit * 0.4 - 0.46 * damp), peel);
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
		c *= (0.84 + tile * 0.22 + grit * 0.38 + fleck * 0.29 - stain * 0.16) * (1.0 - seam * 0.42 - wet * 0.26);
		rough = mix(0.43 + tile * 0.08 + seam * 0.23, 0.12, wet);
		SPECULAR = mix(0.28, 0.72, wet);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(fleck, 0.0, grit, 0.0)).xyz * mix(0.065, 0.012, wet));
	} else if (kind == 3) {
		c *= 0.91 + 0.42 * noise_at((UV + stain * 0.012) * vec2(4.0, 180.0)) + 0.31 * stain;
		rough = 0.55;
	} else if (kind == 4) {
		c *= 0.91 + 0.41 * stain + 0.35 * grit;
		rough = 0.98;
	} else if (kind == 5) {
		float rust = smoothstep(0.33, 0.47, stain + fleck * 0.34);
		c = mix(c, vec3(0.37, 0.214, 0.125), rust);
		METALLIC = 0.58 - rust * 0.5;
		rough = 0.37 + rust * 0.44 + fleck * 0.16;
	} else if (kind == 6) {
		EMISSION = c * (1.07 + 0.09 * stain);
		c = vec3(0.0);
	} else if (kind == 7) {
		vec2 lattice = vec2(UV.x + UV.y, UV.x - UV.y) * 12.0;
		float drip = noise_at(UV * vec2(52.0, 2.0));
		float wire = joint(lattice, 0.021);
		c *= 0.34;
		EMISSION = COLOR.rgb * (0.38 + 0.25 * stain + 0.1 * drip) * (1.0 - 0.85 * wire);
		rough = 0.19 + 0.11 * drip;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}

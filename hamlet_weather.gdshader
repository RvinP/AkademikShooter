shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying flat float finish;
varying flat float seed;
varying float height;
varying vec2 pane;

void vertex() {
	finish = INSTANCE_CUSTOM.x;
	seed = dot(MODEL_MATRIX[3].xz, vec2(3.13, 1.71));
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX * size;
	vec3 n = abs(NORMAL);
	UV = n.y > max(n.x, n.z) ? p.xz : (n.x > n.z ? p.zy : p.xy);
	if (finish == 0.0 && size.y > max(size.x, size.z)) {
		UV = UV.yx;
	} else if (finish == 3.0 || finish == 4.0) {
		UV = vec2(p.z, height);
	}
	pane = VERTEX.xy;
}

void fragment() {
	int kind = int(finish + 0.5);
	vec2 uv = UV + fract(seed) * 7.0;
	float stain = texture(grain, uv * 0.017).r - 0.5;
	float grit = texture(grain, uv * 0.48).r - 0.5;
	float aa = max(0.001, length(fwidth(UV)) * 0.5);
	vec3 c = COLOR.rgb;
	float relief = grit * 0.006;
	ROUGHNESS = 0.81;
	if (kind == 5) {
		float flicker = 0.95 + 0.045 * sin(TIME * 3.1 + seed) + 0.025 * sin(TIME * 8.3 + seed);
		float light = 1.0 - 0.64 * dot(pane, pane) - 0.35 * pane.y;
		EMISSION = c * flicker * light * (1.24 + 0.34 * stain);
		c = vec3(0.0);
	} else if (kind == 1 || kind == 4) {
		bool slate = kind == 4;
		vec2 tile = slate ? vec2(0.185, 0.235) : vec2(0.54, 0.24);
		vec2 grid = UV + (slate ? vec2(0.0) : vec2(stain * 0.032, grit * 0.008));
		grid /= tile;
		grid.x += floor(grid.y) * 0.47;
		vec2 edge = abs(fract(grid + 0.5) - 0.5) * tile;
		float id = textureLod(grain, (floor(grid) + 0.5) / 128.0, 0.0).r;
		float seam = smoothstep(0.004 - aa, 0.011 + aa, min(edge.x, edge.y));
		float face = mix(seam, 0.94, smoothstep(0.02, 0.09, aa));
		c *= (0.79 + id * 0.39) * (0.42 + 0.58 * face);
		relief += face * 0.013 + id * 0.004;
	} else if (kind == 6) {
		METALLIC = 0.46;
		ROUGHNESS = 0.4 + stain * 0.24;
	} else {
		bool upright = kind != 0;
		vec2 wood = upright ? uv.yx : uv;
		wood.y += stain * 0.032;
		float fiber = texture(grain, wood * vec2(0.014, 0.42)).r - 0.5;
		float strip = kind == 3 ? 0.45 : 0.19;
		float joint = abs(fract(wood.y / strip + 0.5) - 0.5) * strip;
		float groove = 1.0 - smoothstep(0.002 - aa, 0.009 + aa, joint);
		groove *= 1.0 - smoothstep(0.016, 0.075, aa);
		c *= 1.0 + fiber * 0.49 - groove * 0.48;
		relief += fiber * 0.009 - groove * 0.006;
	}
	c *= 1.0 + stain * 0.4 + grit * 0.23;
	ALBEDO = c * mix(0.46, 1.0, smoothstep(-0.15, 0.86, height + stain * 0.21));
	vec3 r = cross(dFdy(VERTEX), NORMAL);
	vec3 s = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r);
	NORMAL = normalize(NORMAL - (dFdx(relief) * r + dFdy(relief) * s) * sign(det) / max(0.000001, abs(det)));
}

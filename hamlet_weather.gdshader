shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 site;

void vertex() {
	site = VERTEX;
}

float finger(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 axis = b - a;
	float t = clamp(dot(p - a, axis) / dot(axis, axis), 0.0, 1.0);
	return length(p - a - t * axis) - radius * (1.0 - 0.21 * t);
}

float hand(vec2 p) {
	float d = length(p * vec2(1.0, 0.88)) - 0.255;
	d = min(d, finger(p, vec2(-0.15, 0.01), vec2(-0.44, 0.24), 0.085));
	d = min(d, finger(p, vec2(-0.16, 0.17), vec2(-0.245, 0.58), 0.061));
	d = min(d, finger(p, vec2(-0.04, 0.2), vec2(-0.058, 0.68), 0.066));
	d = min(d, finger(p, vec2(0.08, 0.16), vec2(0.16, 0.61), 0.06));
	d = min(d, finger(p, vec2(0.17, 0.09), vec2(0.32, 0.46), 0.055));
	return min(d, finger(p, vec2(0.0, -0.15), vec2(0.02, -0.36), 0.133));
}

void fragment() {
	int kind = int(COLOR.a * 255.0 + 0.5);
	vec2 p = site.xz + site.y * vec2(0.73, 0.49);
	float wash = texture(grain, p * 0.014).r - 0.5;
	float grainy = texture(grain, p * 0.38).r - 0.5;
	float marbling = texture(grain, (p + wash * 0.13) * 0.066).r - 0.5;
	float aa = max(0.0005, length(fwidth(UV)) * 0.46);
	float relief = marbling * 0.011 + grainy * 0.004;
	vec3 c = COLOR.rgb * (1.0 + wash * 0.43 + marbling * 0.34 + grainy * 0.19);
	ROUGHNESS = 0.86;
	if (kind == 3 || kind == 4) {
		float nap = texture(grain, UV * vec2(0.84, 0.14) + wash * 0.012).r - 0.5;
		c *= 1.0 + nap * 0.34;
		relief += nap * 0.004;
		vec2 mark;
		if (kind == 3) {
			vec2 uv = UV + vec2(0.027 * marbling, 0.15 * wash + 0.11 * marbling);
			float row = floor(uv.x);
			float id = textureLod(grain, vec2(row + 0.5, 0.5) / 128.0, 0.0).r;
			float belt = uv.y + id * 0.37;
			float seam = abs(fract(belt / 1.19 + 0.5) - 0.5) * 1.19;
			float side = abs(fract(uv.x + 0.5) - 0.5);
			float join = 1.0 - smoothstep(0.009 - aa, 0.026 + aa, min(seam, side));
			float loop = fract((uv.x + seam * 0.24) * 16.0);
			float stitches = (1.0 - smoothstep(0.04, 0.055, seam)) * (1.0 - smoothstep(0.066, 0.17, abs(loop - 0.5)));
			stitches *= 1.0 - smoothstep(0.009, 0.042, aa);
			c *= 0.8 + id * 0.38 - 0.51 * join + 0.49 * stitches;
			relief += 0.014 * join + 0.016 * stitches;
			float stripe = abs(uv.y - 0.91 - 0.32 * abs(fract(uv.x) - 0.5));
			c = mix(c, c * vec3(0.8, 0.28, 0.15), (1.0 - smoothstep(0.041 - aa, 0.078 + aa, stripe)) * (0.75 + grainy * 0.38));
			mark = vec2((abs(UV.x - 5.0) - 4.5) * 2.43, (UV.y - 1.54) * 1.59);
			float glow = smoothstep(0.45, 1.25, site.y) * (1.0 - smoothstep(1.6, 3.4, site.y));
			EMISSION = c * vec3(0.29, 0.092, 0.03) * glow * (0.88 + 0.08 * sin(TIME * 6.1 + site.x));
		} else {
			mark = vec2((abs(UV.x) - 0.37) * 1.57, (UV.y - 0.42) * 1.53);
			mark.x += 0.19 * mark.y;
			c *= 1.0 - 0.47 * smoothstep(0.67, 1.0, max(abs(UV.x), abs(2.0 * UV.y - 1.0)));
		}
		float ink = hand(mark) + 0.046 * grainy + 0.031 * marbling;
		float print_mask = 1.0 - smoothstep(-aa, 0.021 + aa, ink);
		c = mix(c, c * vec3(0.64, 0.13, 0.08), print_mask * (0.89 + 0.19 * grainy));
	} else if (kind == 7) {
		float heat = max(0.0, 0.59 + marbling * 1.54 + grainy * 0.76);
		EMISSION = c * heat * (1.22 + 0.18 * sin(TIME * 8.7 + site.x * 7.0));
		c *= 0.16;
	} else if (kind == 8) {
		float slit = abs(UV.x - 0.5 + 0.026 * wash);
		float crack = 1.0 - smoothstep(0.002, 0.018 + aa, slit);
		float warmth = 1.0 - smoothstep(0.29, 2.24, UV.y);
		EMISSION = vec3(1.0, 0.32, 0.069) * warmth * (crack + exp(-slit * 8.0) * 0.43);
	} else if (kind == 2) {
		float wrap = sin(UV.y * 206.0 + UV.x * 6.28 + wash * 0.5) * (1.0 - smoothstep(0.01, 0.13, aa));
		c *= 0.86 + wrap * 0.35;
		relief += wrap * 0.004;
	} else if (kind != 6) {
		float fiber = texture(grain, UV * vec2(0.23, 0.021) + marbling * 0.012).r - 0.5;
		c *= 1.0 + fiber * 0.48;
		relief += fiber * 0.008;
		if (kind == 1) {
			c *= 0.9 + 0.12 * smoothstep(0.0, 1.62, site.y);
			ROUGHNESS = 0.53;
		} else if (kind == 5) {
			c = mix(c, vec3(0.74, 0.52, 0.32), smoothstep(0.21, 0.39, fiber + marbling * 0.42));
			ROUGHNESS = 0.32;
		}
	}
	ALBEDO = c * mix(0.36, 1.0, smoothstep(-0.17, 0.67, site.y + wash * 0.26));
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r = cross(dy, NORMAL);
	vec3 s = cross(NORMAL, dx);
	float det = dot(dx, r);
	NORMAL = normalize(NORMAL - (dFdx(relief) * r + dFdy(relief) * s) * sign(det) / max(0.000001, abs(det)));
}

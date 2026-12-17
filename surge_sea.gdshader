shader_type spatial;
render_mode cull_disabled;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform vec3 motion;
varying vec3 water;
varying float distance_in;

vec3 wave(vec2 p, vec2 k, float phase, float amplitude) {
	float a = dot(k, p) - phase;
	return amplitude * vec3(sin(a), k * cos(a));
}

void vertex() {
	vec2 p = VERTEX.xz;
	vec2 edge = max(abs(p) - vec2(80.0, 115.0), vec2(0.0));
	p += sign(p) * edge * edge * vec2(0.09, 0.15);
	p.y -= 35.0;
	float t = motion.x;
	vec3 offset = wave(p, vec2(0.067, 0.0), -0.58*t, 6.0) + wave(p, vec2(0.24, 0.0), 0.97*t, 1.75);
	float d = motion.y - p.y + offset.x;
	vec3 crest = wave(p, vec2(0.09, 0.0), -1.3*t, 4.8) + wave(p, vec2(0.31, 0.0), 0.95*t, 2.6);
	crest.x += 18.0;
	vec3 swell = wave(p, vec2(0.083, 0.235), 1.52*t, 0.79)
		+ wave(p, vec2(-0.26, 0.32), 1.97*t, 0.46)
		+ wave(p, vec2(0.48, 0.62), 2.76*t, 0.24);
	float face = smoothstep(-16.0, 2.0, d);
	float lip = 1.0 - smoothstep(2.0, 33.0, d);
	float h = 26.5 + swell.x + lip * crest.x;
	float u = clamp((d + 16.0) / 18.0, 0.0, 1.0);
	float v = clamp((d - 2.0) / 31.0, 0.0, 1.0);
	float slope = h * u * (1.0 - u) / 3.0 - crest.x * v * (1.0 - v) * (6.0 / 31.0);
	vec2 gradient = motion.z * (face * (swell.yz + lip * crest.yz) + slope * vec2(offset.y, -1.0));
	NORMAL = normalize(vec3(-gradient.x, 1.0, -gradient.y));
	VERTEX = vec3(p.x, -2.5 + motion.z * face * h, p.y);
	water = VERTEX;
	distance_in = d;
}

void fragment() {
	float t = motion.x;
	vec2 p = water.xz;
	p.y += 0.82 * min(distance_in, 2.0) - 0.64 * water.y - 1.4*t;
	float roll = texture(turbulence, p * vec2(0.003, 0.006) + vec2(0.004*t, 0.0)).r - 0.5;
	vec2 q = p + vec2(1.7, 0.72) * roll;
	float curl = texture(turbulence, q * vec2(0.013, 0.032) - vec2(0.004, 0.011)*t).r - 0.5;
	float chop = texture(turbulence, q.yx * vec2(0.074, 0.038) + vec2(0.023, 0.012)*t).r - 0.5;
	float flecks = texture(turbulence, q * 0.22 + curl * 0.11).r - 0.5;
	vec2 ripples = vec2(curl + 0.49*flecks, 1.4*chop + roll);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(ripples.x, 0.0, ripples.y) * 0.56);
	float lace = abs(curl + 0.62*chop + 0.22*flecks);
	float veins = 1.0 - smoothstep(0.0, 0.046 + fwidth(lace), lace);
	if (FRONT_FACING) {
		float lip = 1.0 - smoothstep(1.0, 10.0, abs(distance_in - 2.0 + 7.0*roll));
		float wall = 1.0 - smoothstep(11.0, 34.0, distance_in);
		float peaks = smoothstep(24.42, 25.52, water.y);
		float aeration = 0.48*peaks + 0.25*wall + 0.55*lip + roll + 0.46*chop + 0.31*flecks;
		float foam = smoothstep(0.52, 0.98, aeration + 0.19*veins);
		float wash = smoothstep(0.24, 0.79, aeration) * (0.25 + 0.75*veins);
		foam = max(foam, wash);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		vec3 deep = mix(vec3(0.012, 0.048, 0.077), vec3(0.062, 0.29, 0.305), clamp(0.21 + 0.5*peaks + 0.64*roll + 0.24*lip, 0.0, 1.0));
		ALBEDO = mix(deep, vec3(0.73, 0.87, 0.86) + flecks*0.19, foam);
		EMISSION = deep * (0.13 + 0.47*rim) + vec3(0.16, 0.21, 0.22)*foam;
		ROUGHNESS = mix(0.16 + 0.14*chop, 0.68, foam);
		SPECULAR = mix(0.4, 0.18, foam);
	} else {
		float light = 0.58 + roll + 0.34*curl + 0.16*veins;
		ALBEDO = vec3(0.01, 0.065, 0.075);
		EMISSION = vec3(0.035, 0.24, 0.265) * light;
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
	}
}

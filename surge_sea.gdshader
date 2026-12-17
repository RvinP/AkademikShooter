shader_type spatial;
render_mode cull_disabled;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform vec2 target;
uniform float radius = 1.0;
uniform float danger;
uniform float splash;
uniform vec2 monster;
varying vec3 water;

vec3 wave(vec2 p, vec2 k, float phase, float amplitude) {
	float a = dot(k, p) - phase;
	return amplitude * vec3(sin(a), k * cos(a));
}

void vertex() {
	vec2 p = VERTEX.xz;
	vec2 edge = max(abs(p) - vec2(68.0, 86.0), vec2(0.0));
	p += sign(p) * edge * edge * vec2(0.12, 0.14);
	vec3 swell = wave(p, vec2(0.083, 0.235), 1.52*age, 0.79)
		+ wave(p, vec2(-0.26, 0.32), 1.97*age, 0.46)
		+ wave(p, vec2(0.48, 0.62), 2.76*age, 0.24);
	NORMAL = normalize(vec3(-swell.y, 1.0, -swell.z));
	VERTEX = vec3(p.x, swell.x, p.y);
	water = VERTEX;
}

void fragment() {
	float t = age;
	vec2 p = water.xz;
	p.y -= 0.64 * water.y + 1.4*t;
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
		float dist = distance(water.xz, target);
		float crash = splash * (1.0 - smoothstep(1.0, 5.0, abs(dist - 13.0*(1.0-splash) + 2.0*roll)));
		float wake = 1.0 - smoothstep(24.0, 43.0, distance(water.xz, monster) + 9.0*roll);
		float peaks = smoothstep(0.42, 1.52, water.y);
		float aeration = 0.48*peaks + 0.55*wake + crash + roll + 0.46*chop + 0.31*flecks;
		float foam = smoothstep(0.52, 0.98, aeration + 0.19*veins);
		float wash = smoothstep(0.24, 0.79, aeration) * (0.25 + 0.75*veins);
		foam = max(foam, wash);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		vec3 deep = mix(vec3(0.012, 0.048, 0.077), vec3(0.062, 0.29, 0.305), clamp(0.21 + 0.5*peaks + 0.64*roll + 0.24*wake, 0.0, 1.0));
		ALBEDO = mix(deep, vec3(0.73, 0.87, 0.86) + flecks*0.19, foam);
		EMISSION = deep * (0.13 + 0.47*rim) + vec3(0.16, 0.21, 0.22)*foam;
		float ring = 1.0 - smoothstep(0.05, 0.48, abs(dist - radius) + 0.25*chop);
		float boil = 1.0 - smoothstep(0.0, radius, dist);
		EMISSION += vec3(1.0, 0.22, 0.035) * sqrt(danger) * (ring + boil * (0.5 + veins));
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

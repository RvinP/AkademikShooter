shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
varying vec3 skin;
varying float flare;
varying vec3 fire;
varying float heat;

void vertex() {
	skin = VERTEX;
	float seed = INSTANCE_CUSTOM.r;
	float run = INSTANCE_CUSTOM.g;
	float strike = INSTANCE_CUSTOM.b;
	float pain = INSTANCE_CUSTOM.a;
	bool winged = UV.y > 0.5;
	float phase = seed * TAU + age * (winged ? 7.0 + 3.0 * seed : 13.0 + 5.0 * seed);
	float sway = sin(phase);
	float side = sign(VERTEX.x);
	float stride = sway * side * run;
	if (UV.x > 2.5) {
		float flap = 0.76 * sin(phase + 0.55 * VERTEX.z) - 0.17;
		vec2 span = vec2(abs(VERTEX.x) - 0.4, VERTEX.y - 0.5);
		span = mat2(vec2(cos(flap), sin(flap)), vec2(-sin(flap), cos(flap))) * span;
		VERTEX.xy = vec2(side * (0.4 + span.x), 0.5 + span.y);
	} else if (UV.x > 1.5) {
		float reach = 1.0 - smoothstep(-0.26, 0.53, VERTEX.y);
		VERTEX.z += reach * (1.16 * strike - 0.44 * stride);
		VERTEX.y += reach * (0.76 * strike + 0.17 * stride);
		VERTEX.x -= reach * side * 0.41 * strike;
	} else if (UV.x > 0.5) {
		float foot = smoothstep(0.39, 1.29, -VERTEX.y);
		VERTEX.z += foot * (winged ? -0.88 : 0.59 * stride);
		VERTEX.y += foot * (winged ? 0.73 : max(0.0, side * cos(phase)) * run * 0.32);
	}
	if (UV.x < 0.5) {
		float bend = smoothstep(-0.15, 0.88, VERTEX.y) * (0.27 + strike * 0.16 + 0.09 * sway);
		VERTEX.y -= bend;
		VERTEX.z += bend * 0.68;
	}
	float upright = smoothstep(-1.3, 0.24, VERTEX.y);
	VERTEX.y += winged ? 0.21 * sway : 0.109 * run * abs(sway) * upright;
	VERTEX.z += upright * (0.41 * strike - 0.32 * pain);
	VERTEX.x *= 0.89 + 0.24 * seed;
	flare = pain + strike * 0.19;
	if (UV.x < -0.5) {
		flare += 1.82 + 0.38 * sway;
	}
	fire = winged ? vec3(0.17, 0.69, 1.0) : vec3(1.0, 0.24, 0.038);
	float tips = smoothstep(1.16, 1.96, skin.y);
	float talons = smoothstep(0.9, 1.41, skin.z);
	heat = (0.17 + 0.7 * tips + talons + 2.5 * COLOR.a) * (0.78 + 0.22 * sway);
	COLOR.rgb *= mix(vec3(0.89, 0.58, 0.68), vec3(1.13, 1.06, 0.95), seed);
}

void fragment() {
	float mottling = texture(grain, skin.xy * 0.72 + skin.z * vec2(0.21, 0.44)).r;
	float cranium = smoothstep(0.44, 0.82, skin.y) * smoothstep(0.14, 0.71, skin.z);
	vec3 crust = COLOR.rgb * (0.5 + 0.97 * mottling);
	float cut = texture(grain, skin.xy * vec2(3.2, 0.81) + skin.z * 1.03).r;
	crust *= 0.58 + 0.82 * cut;
	float rim = 1.0 - abs(dot(VIEW, NORMAL));
	float socket = 1.0 - smoothstep(0.07, 0.28, length(vec3(abs(skin.x) - 0.17, skin.y - 0.85, skin.z - 0.96)));
	crust += fire * socket * 0.41;
	float reflected = max(0.0, dot(NORMAL, normalize(vec3(0.52, -0.38, 0.76))));
	crust += (0.26 + 0.46 * cranium) * reflected * vec3(0.9, 0.56, 0.31) * (0.48 + cut);
	ALBEDO = crust * 1.24;
	ROUGHNESS = 0.31 + 0.39 * mottling;
	float fracture = smoothstep(0.61, 0.72, mottling);
	EMISSION = crust * (0.46 + 0.8 * rim * rim) + fire * (flare + heat * (0.37 + fracture + rim * rim));
}

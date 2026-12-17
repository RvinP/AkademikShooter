shader_type spatial;

uniform sampler2D costume : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mottling : repeat_enable, filter_linear_mipmap;
uniform vec4 eyes;
uniform vec2 mouth;
varying flat vec4 condition;
varying flat float form;
varying flat vec3 dye;

vec2 eye_offset(vec2 px) {
	vec2 d = px - (distance(px, eyes.xy) < distance(px, eyes.zw) ? eyes.xy : eyes.zw);
	d.y += d.x * (eyes.y - eyes.w) / (eyes.z - eyes.x);
	return d;
}

vec2 jaw_offset(vec2 px) {
	vec2 d = px - mouth;
	d.y += d.x * (eyes.y - eyes.w) / (eyes.z - eyes.x) * 0.64;
	return d;
}

void vertex() {
	condition = INSTANCE_CUSTOM;
	float bits = round(condition.w * 11.0);
	form = floor(bits * 0.5);
	condition.w = mod(bits, 2.0);
	condition.z = round(condition.z * 1024.0);
	dye = 0.99 + 0.24 * cos(condition.x * 6.283 + vec3(0.0, 2.1, 4.2));
	vec2 px = UV * 2048.0;
	if (px.x < 800.0 && px.y < 480.0) {
		vec2 socket = eye_offset(px) / vec2(41.0, 30.0);
		vec2 jaw = jaw_offset(px);
		float jaw_weight = 1.0 - smoothstep(44.0, 102.0, abs(jaw.x));
		float gape = fract(condition.x * 4.7);
		VERTEX.z -= 0.008 * (1.0 - smoothstep(0.0, 1.0, dot(socket, socket)));
		VERTEX.z -= 0.012 * jaw_weight * (1.0 - smoothstep(0.0, 27.0, abs(jaw.y)));
		VERTEX.y -= 0.018 * gape * jaw_weight * smoothstep(-8.0, 26.0, jaw.y);
	} else if (px.x < 1100.0) {
		float shoulder = 1.0 - smoothstep(0.0, 0.29, abs(VERTEX.y - 1.39));
		VERTEX.x *= 0.94 + shoulder * (form == 3.0 ? 0.23 : 0.09);
		VERTEX.z -= 0.036 * shoulder * (1.0 - smoothstep(-0.15, 0.0, VERTEX.z));
	}
}

vec3 uniform_dye(vec3 base, float value, vec2 px, float rot, bool coat, bool sleeve) {
	if (form == 1.0 && (coat || sleeve)) {
		float stripe = 1.0 - smoothstep(18.0, 25.0, abs(px.y - (coat ? 1020.0 : 360.0)));
		vec3 fabric = mix(vec3(0.94, 0.39, 0.12), vec3(0.87, 0.84, 0.73), stripe);
		return mix(base, fabric * (0.27 + value + stripe * 0.19), 0.82);
	}
	if (form == 2.0) {
		return mix(base * 0.69, vec3(0.63, 0.73, 0.25) * (0.24 + value), 0.48 + 0.51 * rot);
	}
	if (form == 3.0 && (coat || sleeve)) {
		return mix(base, vec3(0.76, 0.16, 0.11) * (0.21 + value), 0.80);
	}
	if (form == 4.0) {
		float band = smoothstep(0.53, 0.59, fract(px.y / 188.0));
		vec3 fabric = mix(vec3(0.18, 0.28, 0.43), vec3(0.65, 0.76, 0.81), band);
		return mix(base, fabric * (0.23 + value), 0.83);
	}
	if (form == 5.0) {
		float scorch = smoothstep(0.39, 0.62, rot);
		vec3 soot = mix(vec3(0.96, 0.91, 0.83), vec3(0.23, 0.22, 0.21), scorch);
		float cinder = 1.0 - smoothstep(0.0, 0.028, abs(rot - 0.61));
		return soot * (0.18 + value) + cinder * vec3(0.37, 0.11, 0.03);
	}
	return base;
}

void fragment() {
	vec2 px = UV * 2048.0;
	float seed = condition.x;
	vec2 grain = px + vec2(913.0, 521.0) * seed;
	float blotch = texture(mottling, grain / 1270.0).r;
	float crust = texture(mottling, grain / 302.0).r;
	float pore = texture(mottling, grain / 66.0).r;
	float rot = dot(vec3(blotch, crust, pore), vec3(0.50, 0.32, 0.18));
	vec3 cloth = texture(costume, UV, -0.55).rgb;
	float footprint = clamp(fwidth(px.y), 1.0, 14.0);
	if (condition.y > rot) {
		discard;
	}
	float value = dot(cloth, vec3(0.32, 0.54, 0.14));
	bool face = px.x < 800.0 && px.y < 480.0;
	bool sleeve = px.x > 1100.0 && px.y < 960.0;
	bool coat = px.x < 1100.0 && px.y > 480.0;
	bool bare = face || (sleeve && px.y > 758.0) || (coat && px.y < 728.0 && cloth.r > cloth.g);
	vec3 pigment;
	if (bare) {
		vec3 pallor = mix(vec3(0.97, 1.01, 0.96), vec3(1.09, 1.01, 0.86), seed);
		pigment = value * pallor + (cloth - value) * 0.47;
		pigment *= mix(vec3(1.13), vec3(0.74, 0.61, 0.65), smoothstep(0.39, 0.76, rot));
		if (form == 2.0) {
			pigment *= vec3(0.88, 1.09, 0.69);
		} else if (form == 5.0) {
			pigment *= 1.1 - smoothstep(0.51, 0.72, rot) * 0.68;
		}
	} else {
		pigment = uniform_dye(mix(cloth, vec3(value), 0.34) * dye, value, px, rot, coat, sleeve);
		pigment *= 1.12 - 0.47 * smoothstep(0.4, 0.73, rot);
	}
	pigment *= 0.84 + 0.32 * pore;
	float stain = 0.0;
	float eye = 0.0;
	float teeth = 0.0;
	if (face) {
		vec2 d = eye_offset(px);
		float socket = length(d / vec2(42.0, 34.0));
		float bruise = 1.0 - smoothstep(0.25, 1.57, socket + (crust - 0.5) * 0.47);
		pigment *= mix(vec3(1.0), vec3(0.39, 0.23, 0.27), bruise);
		float lid = length(d / vec2(16.0, 8.0));
		eye = 1.0 - smoothstep(0.63, 1.03 + footprint * 0.043, lid);
		float pupil = 1.0 - smoothstep(2.0, 5.3, length(d + vec2(0.0, 1.6)));
		vec3 cataract = vec3(0.78, 0.78, 0.67) * (1.0 - 0.32 * lid - pupil * 0.57);
		pigment = mix(pigment, cataract, eye);
		vec2 jaw = jaw_offset(px);
		float gape = fract(seed * 4.7);
		float torn = (crust - 0.5) * 11.0 + (pore - 0.5) * 4.0;
		float gap = 11.0 + gape * 13.0 - 0.0056 * jaw.x * jaw.x;
		float lip = abs(jaw.y - gape * 4.0) - gap + torn;
		float cavity = 1.0 - smoothstep(-2.0, 3.0 + footprint * 0.3, lip);
		float chip = abs(fract(jaw.x / 11.0 + 0.4 * seed + step(0.0, jaw.y) * 0.32) - 0.5);
		teeth = cavity * smoothstep(-13.0, -6.0, lip - chip * 8.0) * (1.0 - smoothstep(29.0, 46.0, abs(jaw.x)));
		teeth *= 1.0 - smoothstep(0.34, 0.51, chip) * (1.0 - footprint / 14.0);
		pigment = mix(pigment, vec3(0.058, 0.016, 0.018), cavity);
		pigment = mix(pigment, vec3(0.74, 0.63, 0.47) * (0.57 + crust * 0.65), teeth);
		float side = seed < 0.5 ? -1.0 : 1.0;
		vec2 cheek = jaw - vec2(side * (63.0 + 22.0 * gape), -39.0);
		cheek.x += side * cheek.y * 0.49;
		stain = 1.0 - smoothstep(0.11, 1.16, length(cheek / vec2(23.0, 61.0)) + torn * 0.065);
		stain += 0.91 * (1.0 - smoothstep(0.0, 18.0, abs(lip)));
		stain += smoothstep(0.0, 26.0, jaw.y) * (1.0 - smoothstep(5.0, 52.0, abs(jaw.x - side * 17.0 + torn)));
		stain *= 1.0 - cavity;
		stain += condition.w * smoothstep(417.0, 450.0, px.y);
	} else if (coat) {
		vec2 throat = px - vec2(548.0, 572.0);
		throat.x += (seed - 0.5) * (px.y - 520.0) * 0.73;
		stain = 0.86 * (1.0 - smoothstep(0.19, 1.13, length(throat / vec2(113.0, 462.0))));
		stain += condition.w * (1.0 - smoothstep(555.0, 793.0, px.y));
		float arms = mod(condition.z, 4.0);
		float cut = px.x > 548.0 ? mod(arms, 2.0) : floor(arms * 0.5);
		stain += cut * (1.0 - smoothstep(0.24, 1.20, length(vec2(abs(px.x - 548.0) - 262.0, px.y - 787.0) / vec2(145.0, 329.0))));
		float wound = floor(condition.z * 0.25) - 1.0;
		if (wound >= 0.0) {
			vec2 hit = (vec2(mod(wound, 16.0), floor(wound / 16.0)) + 0.5) / vec2(16.0, 8.0);
			vec2 tear = px - vec2(8.5, 492.5) - hit * vec2(1079.0, 1519.0);
			tear.x = min(abs(tear.x), 1079.0 - abs(tear.x));
			float hole = length(tear / vec2(104.0, 189.0));
			stain += 1.35 * (1.0 - smoothstep(0.19, 1.21, hole));
			pigment *= smoothstep(0.0, 0.4, hole);
		}
	} else if (sleeve) {
		stain = 0.84 * smoothstep(662.0, 953.0, px.y);
		stain += step(1023.0, condition.z) * (1.0 - smoothstep(80.0, 206.0, px.y));
	} else {
		stain = step(1023.0, condition.z) * (1.0 - smoothstep(1040.0, 1210.0, px.y));
	}
	float wet = smoothstep(0.69, 0.89, stain * 0.66 + rot * 0.77 + (pore - 0.5) * 0.23);
	vec3 blood = vec3(0.38, 0.037, 0.045) * (0.31 + crust * 0.48 + value * 0.51);
	ALBEDO = mix(pigment, blood, wet * 0.89);
	ROUGHNESS = 0.93 - 0.34 * wet - 0.38 * eye - 0.16 * teeth;
	SPECULAR = 0.18 + 0.11 * wet + 0.21 * eye;
	float edge = 1.0 - max(0.0, dot(NORMAL, VIEW));
	EMISSION = ALBEDO * ((bare ? 0.30 : 0.17) + 0.13 * edge * edge);
}

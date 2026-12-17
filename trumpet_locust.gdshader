shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float age;
uniform float lift;
uniform vec2 rush;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.rgb;
	bool charge = INSTANCE_CUSTOM.a > 0.75;
	bool close = INSTANCE_CUSTOM.a > 0.25;
	float phase = seed.y * 6.283185 + (6.2 + 2.3 * seed.z) * age;
	vec3 v = VERTEX;
	if (COLOR.a > 0.5) {
		float flap = 0.31 + 0.96 * sin(phase * 5.3 + v.z * 1.3);
		v.y += abs(v.x) * sin(flap);
		v.x *= cos(flap);
	}
	float size = 0.45 + 0.52 * seed.x;
	vec3 center;
	if (charge) {
		float spread = 4.0 * rush.x * (1.0 - rush.x);
		float spin = seed.x * 6.283185 + rush.x * (7.0 + 2.0 * seed.z);
		float radius = (0.34 + 1.2 * seed.y) * spread;
		center = vec3(cos(spin) * radius, sin(spin) * radius * 0.78, -seed.z * rush.y * 0.24 * spread);
		size *= 0.93 * smoothstep(0.0, 0.45, spread);
		if (INSTANCE_ID == 0) {
			center = vec3(0.0);
			size = 0.82;
		}
	} else {
		float speed = close ? 0.57 + 0.22 * seed.y : 0.21 + 0.13 * seed.y;
		float angle = seed.x * 6.283185 + age * speed;
		float bank = 0.31 * sin(phase * 0.81);
		float orbit = (close ? 7.0 : 17.0) + seed.z * (close ? 8.0 : 10.0);
		orbit += 1.5 * sin(3.0 * angle + 1.2 * age) + 0.34 * cos(phase);
		vec2 radial = vec2(sin(angle), -cos(angle));
		center.xz = radial * orbit;
		center.z -= close ? 2.0 : 0.0;
		float arch = sin(3.0 * angle + age * 0.39) + 0.53 * sin(7.0 * angle - age * 0.33);
		center.y = close ? 5.7 + 4.7 * seed.y + 1.1 * arch : 10.0 + 8.2 * seed.y + 2.7 * arch;
		center.y += lift + bank + 0.57 * sin(phase * 0.48);
		float clearing = 1.0 - smoothstep(2.1, 8.2, abs(center.x - 3.2));
		center.y += clearing * (close ? 0.0 : 7.4) * smoothstep(10.0, 17.0, -center.z);
		center.xz += CAMERA_POSITION_WORLD.xz - vec2(1.0, -2.0);
		size = close ? 0.58 + 0.47 * seed.z : 0.14 + 0.36 * seed.z;
		v.xy = mat2(vec2(cos(bank), sin(bank)), vec2(-sin(bank), cos(bank))) * v.xy;
		v.xz = radial * v.x + vec2(-radial.y, radial.x) * v.z;
	}
	float distance_to_eye = distance((MODEL_MATRIX * vec4(center, 1.0)).xyz, CAMERA_POSITION_WORLD);
	size *= smoothstep(0.24, charge ? 3.8 : 6.1, distance_to_eye);
	VERTEX = center + v * size;
	float value = COLOR.r;
	vec3 shell = mix(vec3(0.018, 0.011, 0.024), vec3(0.52, 0.33, 0.18), value * value);
	if (charge) {
		shell = mix(vec3(0.3, 0.052, 0.005), vec3(1.7, 0.74, 0.043), value);
	} else if (value > 0.97) {
		shell = vec3(1.0, 0.37, 0.044);
	}
	COLOR.rgb = shell;
}

void fragment() {
	ALBEDO = COLOR.rgb;
}

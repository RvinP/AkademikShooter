shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float age;
uniform vec2 span;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float phase = seed.x * 6.283185 + (5.0 + 4.0 * seed.y) * age;
	float leader = INSTANCE_ID < 32 ? 1.0 : 0.0;
	float depth = seed.z * (1.0 - 0.86 * leader);
	float dive = 1.0 - smoothstep(0.06, 0.91, age - depth * 0.31);
	float rise = smoothstep(2.42, 2.9, age);
	float lift = dive + rise;
	float roll = phase + 2.7 * depth;
	float bank = 0.57 * cos(roll);
	vec3 center;
	center.x = span.x * ((seed.w * 2.0 - 1.0) * 0.81 + 0.19 * sin(roll));
	center.x *= 1.0 + lift * 0.73;
	center.y = 0.33 + 4.7 * seed.y * seed.y + 0.65 * cos(roll);
	center.y += lift * (7.2 + 1.7 * seed.x + sin(center.x));
	center.z = -span.y * depth + 0.25 * sin(phase);
	vec3 v = VERTEX;
	float beat = sin(phase * 6.4 + 1.6 * v.z);
	if (COLOR.a > 0.5) {
		float flap = 0.24 + 1.04 * beat;
		v.y += abs(v.x) * sin(flap);
		v.x *= cos(flap);
	}
	v.xy = mat2(vec2(cos(bank), sin(bank)), vec2(-sin(bank), cos(bank))) * v.xy;
	float pitch = 0.62 * (dive - rise) + 0.23 * sin(roll);
	v.yz = mat2(vec2(cos(pitch), sin(pitch)), vec2(-sin(pitch), cos(pitch))) * v.yz;
	float size = 0.23 + 0.32 * seed.x + 0.51 * leader;
	float proximity = distance((MODEL_MATRIX * vec4(center, 1.0)).xyz, CAMERA_POSITION_WORLD);
	VERTEX = center + v * size * smoothstep(0.18, 1.66, proximity);
	float tone = COLOR.r;
	vec3 shell = mix(vec3(0.006, 0.003, 0.012), vec3(0.46, 0.17, 0.035), tone * tone);
	if (COLOR.a > 0.5) {
		float glint = pow(max(0.0, 1.0 - abs(beat - 0.65)), 6.0);
		shell += vec3(1.0, 0.73, 0.31) * glint * tone;
	} else if (tone > 0.97) {
		shell = vec3(1.6, 0.53, 0.035);
	} else if (tone > 0.7) {
		shell = vec3(0.94, 0.26, 0.016);
	}
	COLOR.rgb = shell;
}

void fragment() {
	ALBEDO = COLOR.rgb;
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

uniform float age;
varying float shine;

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 seed = fract(id * vec3(0.754878, 0.56984, 0.414214) + 0.29);
	float t = age - INSTANCE_CUSTOM.r;
	float angle = id * 2.399963;
	vec3 side = vec3(cos(angle), 0.0, sin(angle));
	vec3 p = side * sqrt(seed.x) * 2.46;
	float phase = fract(seed.y + age * (1.53 + 0.32 * seed.z));
	vec3 v = VERTEX;
	if (t < 0.0 || phase < 0.8) {
		float h = (1.0 - phase * 1.25) * 11.0;
		if (t < 0.0) {
			h = (1.0 - phase) * 10.0 - t * 3.7;
		}
		vec3 wind = vec3(0.16, 1.0, -0.32);
		p += wind * h;
		v = vec3(v.x, 0.0, v.z) * (0.012 + seed.z * 0.018) + wind * v.y * (0.36 + seed.x * 0.78);
	} else {
		float rise = (phase - 0.8) * 5.0;
		p.y = rise * (1.0 - rise) * (1.1 + 3.8 * seed.z);
		p += side * rise * 0.48;
		v *= vec3(0.052, 0.11, 0.052);
	}
	shine = (0.24 + 0.36 * seed.z) * (1.0 - smoothstep(2.05, 2.52, age));
	shine *= smoothstep(0.23, 1.27, length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz));
	VERTEX = p + v;
}

void fragment() {
	ALBEDO = mix(vec3(0.46, 1.0, 0.083), vec3(1.18, 1.22, 0.6), UV.y);
	ALPHA = shine;
}

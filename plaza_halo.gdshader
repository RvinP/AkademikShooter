shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform int kind;
uniform float age;
varying float height;
varying float proximity;

void vertex() {
	height = VERTEX.y + MODEL_MATRIX[3].y;
	proximity = distance(CAMERA_POSITION_WORLD.xz, MODEL_MATRIX[3].xz);
}

void fragment() {
	float u = UV.x * TAU;
	float h = height;
	float flicker = texture(clouds, vec2(UV.x * 5.0, h * 0.1 - age * 0.37)).r;
	float a;
	vec3 c = vec3(0.17, 1.0, 0.81);
	if (kind == 0) {
		float ray = pow(abs(cos(u * 5.0 + age + h * 0.21)), 16.0);
		float pulse = fract(h * 0.22 - age * 0.81);
		float glow = 0.23 + flicker * 0.53 + 0.44 * ray + 0.36 * pow(pulse, 8.0);
		c = mix(c, vec3(0.95, 1.0, 1.0), ray + 0.26 * pulse);
		a = glow * (1.0 - smoothstep(2.0, 13.0, h)) * smoothstep(1.1, 4.5, proximity);
	} else if (kind == 1) {
		float teeth = pow(abs(cos(16.0 * u)), 32.0);
		float arc = 0.13 + teeth * (0.43 + 0.26 * sin(4.0 * u + age * 2.7));
		float rim = 1.0 - smoothstep(arc, arc + 0.04, h);
		c += vec3(0.62, 0.0, 0.22) * rim;
		a = rim + (0.49 + 0.5 * flicker) * exp(-h * 2.13);
	} else {
		float crest = 0.29 + 0.72 * flicker + 0.13 * sin(16.0 * u - 5.0 * age);
		float edge = exp(-abs(h - crest) * 15.0);
		c = vec3(1.0, 0.18 + edge * 0.72, 0.045 + edge * 0.45);
		a = 0.62 * (1.0 - smoothstep(0.0, crest, h)) + edge + 0.47 * exp(-abs(h - crest) * 3.0);
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}

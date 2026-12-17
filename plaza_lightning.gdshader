shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform float surge;
uniform float map_scale;
varying float brightness;
varying float height;
varying flat int arc;

float spark(float key) {
	float n = fract(key * 0.1031);
	n *= n + 33.33;
	return fract(n * n * 2.0) - 0.5;
}

float crack(float step_index, float seed) {
	float key = floor(step_index) + seed;
	return mix(spark(key), spark(key + 1.0), fract(step_index));
}

void vertex() {
	arc = INSTANCE_ID;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	float seed = dot(base.xz, vec2(3.41, 5.79));
	float t = UV.y;
	float edge = UV.x * 2.0 - 1.0;
	brightness = 1.0;
	height = 0.0;
	if (arc == 1) {
		VERTEX = vec3(0.0, 0.35, 0.0) + (right * edge + INV_VIEW_MATRIX[1].xyz * (2.0 * t - 1.0)) * 6.5;
	} else {
		float fork = float(arc - 2);
		float joint = max(0.0, t * 128.0 - 1.0);
		if (arc >= 2) {
			float upper = max(0.0, fork - 6.0);
			joint = floor(10.0 + fork * 3.4 + upper * upper * 0.65);
		}
		height = joint * joint * map_scale / 64.0;
		float shift = smoothstep(0.85, 0.89, surge);
		float bend = 1.55 * crack(joint * 0.093, seed) + 1.13 * crack(joint * 0.31, seed + 17.0);
		bend += 0.59 * spark(joint + seed + shift * 3.0);
		float x = bend * joint * 0.078 * map_scale;
		float width = 0.94 + joint * 0.025 + 0.008 * distance(base, CAMERA_POSITION_WORLD);
		if (arc >= 2) {
			float side = mod(fork, 2.0) * 2.0 - 1.0;
			float span = height * (0.54 + 0.29 * spark(seed + fork));
			float zigzag = crack(t * 11.0, seed + joint) + 0.37 * crack(t * 37.0, seed + fork);
			x += side * span * (t + 0.27 * zigzag * smoothstep(0.0, 0.25, t));
			height -= height * t * (0.61 + 0.53 * spark(joint - seed));
			width *= 0.48 * (1.0 - t);
			brightness = 0.88 * (1.0 - smoothstep(0.53, 1.0, t));
		} else if (t == 0.0) {
			height = -3.2;
		}
		VERTEX = vec3(0.0, height, 0.0) + right * (x + edge * width);
	}
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float age = 1.0 - surge;
	float return_stroke = exp(-6.0 * abs(age * 7.0 - 1.0 / (1.0 + 0.09 * height)));
	float power = (0.74 + 0.98 * return_stroke + 0.56 * exp(-age * 27.0)) * smoothstep(0.48, 0.81, surge);
	vec3 gold = vec3(1.0, 0.45, 0.064);
	vec3 white = vec3(1.0, 0.98, 0.83);
	if (arc == 1) {
		float radius = length(uv);
		float glare = exp(-4.1 * radius) + 0.56 * exp(-49.0 * abs(uv.y));
		ALBEDO = mix(gold, white, exp(-5.4 * radius)) * (2.5 * glare) * (1.0 - smoothstep(0.46, 1.0, radius));
	} else {
		float d = abs(uv.x);
		float core = 1.0 - smoothstep(0.056, 0.11 + min(0.18, fwidth(uv.x)), d);
		ALBEDO = white * core * 1.75 + gold * (1.36 * exp(-8.1 * d) + 0.26 * (1.0 - d));
	}
	ALPHA = brightness * power;
}

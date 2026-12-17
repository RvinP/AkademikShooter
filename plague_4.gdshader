shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform float age;
uniform float live;
varying float energy;
varying float heat;

float spark(float seed) {
	return fract(sin(seed * 19.17) * 4137.25) - 0.5;
}

vec3 stem(float t, float seed) {
	float y = t * t * 36.0;
	vec2 shift = vec2(spark(seed + t), spark(seed - t)) * (0.32 + t * 2.8);
	shift.x += sin(t * 19.0 + seed) * (0.2 + t * 1.8);
	return vec3(shift.x, y - 0.12, shift.y);
}

void vertex() {
	float delay = age - INSTANCE_CUSTOM.b * 3.0;
	float seed = INSTANCE_CUSTOM.b * 276.0 + floor(age * 19.0);
	float branch = float(INSTANCE_ID % 4);
	float t = UV.y;
	float edge = UV.x * 2.0 - 1.0;
	float windup = smoothstep(-0.74, 0.0, delay);
	heat = step(0.0, delay) * (1.0 - smoothstep(live * 0.62, live + 0.08, delay));
	float decay = 1.0 - smoothstep(live, live + 0.46, delay);
	float pulse = 0.7 + 0.6 * spark(seed);
	vec3 across = transpose(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[0].xyz;
	float width = 0.23 + heat * 0.68;
	if (branch > 2.5) {
		float arch = 4.0 * t * (1.0 - t);
		vec3 jump = vec3(spark(seed - t), 0.9 + spark(seed + t), 0.0);
		VERTEX = vec3(t * (INSTANCE_CUSTOM.r - 0.5) * 8.0, 0.12, t * INSTANCE_CUSTOM.g * 4.0);
		VERTEX += jump * arch * (0.48 + 0.57 * windup + 0.65 * heat);
		across = vec3(0.0, 1.0, 0.0);
		energy = (0.56 * pulse + heat) * decay;
	} else {
		if (branch < 0.5) {
			VERTEX = stem(t, seed);
			if (t == 0.0) {
				VERTEX.y = -1.6;
			}
		} else {
			float side = branch < 1.5 ? -1.0 : 1.0;
			vec3 joint = stem(branch < 1.5 ? 0.25 : 0.375, seed);
			vec3 root = vec3(side * 2.05, -0.5, spark(seed) * 2.0);
			vec3 bend = vec3(spark(seed + t), spark(seed - t), spark(seed + t * 3.0));
			VERTEX = mix(joint, root, t) + bend * t * (1.0 - t) * 2.1;
			width *= 0.53 - 0.32 * t;
		}
		float leader = 1.0 - smoothstep(0.4, 2.3, VERTEX.y - 5.0 * windup);
		energy = (leader * pulse * (0.17 + 0.39 * windup) + heat * 1.6) * decay;
	}
	VERTEX += across * edge * width;
}

void fragment() {
	float d = abs(UV.x * 2.0 - 1.0);
	vec3 ember = vec3(1.0, 0.25, 0.012);
	vec3 core = mix(vec3(1.0, 0.67, 0.12), vec3(1.0, 0.98, 0.84), heat);
	ALBEDO = core * (1.0 - smoothstep(0.04, 0.12 + min(fwidth(d), 0.18), d)) + ember * exp(-5.4 * d);
	ALPHA = energy;
}

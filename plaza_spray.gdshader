shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float front;
uniform float map_scale;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float distance_in = (front - CAMERA_POSITION_WORLD.z) / map_scale;
	float depth = smoothstep(-5.0, 0.5, distance_in);
	float dive = smoothstep(0.0, 19.0, distance_in);
	vec2 p = UV * vec2(1.7778, 1.0);
	float wash = texture(clouds, p * 0.48 + vec2(age * 0.11, age * 0.71)).r;
	float foam = texture(clouds, p * 1.06 + vec2(wash * 0.45, age * 0.92)).r;
	float air = texture(clouds, p * 2.78 + vec2(foam * 0.26, age * 1.71)).r;
	float bubbles = smoothstep(0.6, 0.91, air * 0.57 + foam * 0.43);
	float burst = smoothstep(0.31, 0.85, wash + foam * 0.54 - 0.82 * dive);
	vec3 dark = vec3(0.009, 0.058, 0.11) + vec3(0.02, 0.23, 0.27) * wash * (1.0 - UV.y);
	ALBEDO = mix(dark, vec3(0.82, 0.98, 1.0), burst + 0.47 * bubbles);
	ALPHA = depth;
}

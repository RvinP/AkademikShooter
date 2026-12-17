shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
varying float seed;
varying float intensity;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.75487766 + 0.173);
	vec3 base = MODEL_MATRIX[3].xyz;
	vec2 drift = vec2(sin(seed * 37.0 + age), cos(age * 0.76 + seed * 15.0)) * 0.57;
	vec2 offset = mod(base.xz + drift - CAMERA_POSITION_WORLD.xz + 27.0, 54.0) - 27.0;
	base.xz = CAMERA_POSITION_WORLD.xz + offset;
	base.y = fract(seed * 71.0 + age * 0.16) * (8.0 + 5.0 * seed);
	float width = 0.057 + 0.067 * seed;
	intensity = (0.52 + 0.35 * sin(age * 5.8 + seed * 45.0)) * (1.0 - smoothstep(22.0, 27.0, length(offset)));
	intensity *= smoothstep(0.3, 2.2, distance(base, CAMERA_POSITION_WORLD));
	vec3 world = base + INV_VIEW_MATRIX[0].xyz * VERTEX.x * width;
	world.y += (VERTEX.y + 0.5) * 1.7 * width;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float sparks = texture(clouds, vec2(seed + UV.x * 0.22, y * 0.46 - age * 0.81)).r;
	float x = abs(UV.x * 2.0 - 1.0 + (sparks - 0.5) * y);
	float tip = length(vec2(x, (y - 0.14) * 6.4));
	float flare = 1.0 - smoothstep(0.0, 1.0, tip);
	float tail = (1.0 - smoothstep(0.0, 0.83 - y * 0.58, x)) * (1.0 - y) * smoothstep(0.07, 0.15, y);
	ALBEDO = mix(vec3(1.0, 0.145, 0.018), vec3(1.0, 0.94, 0.56), flare + 0.19 * tail);
	ALPHA = (1.81 * flare + tail * (0.28 + sparks)) * intensity;
}

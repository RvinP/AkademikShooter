shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float warning;
uniform float surge;
uniform vec3 sanctuary;
varying float seed;
varying float intensity;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.75487766 + 0.173);
	vec3 base = MODEL_MATRIX[3].xyz;
	vec2 to_edge = base.xz - sanctuary.xy;
	float dist = length(to_edge);
	float fall = fract(age * (0.46 + seed * 0.43) + seed * 37.0);
	vec3 up = vec3(0.0, 1.0, 0.0);
	float width = 0.057 + 0.067 * seed;
	float height = width * 1.7;
	intensity = 0.52 + 0.35 * sin(age * 5.8 + seed * 45.0);
	if (warning > 0.0) {
		float strike = smoothstep(0.86, 1.0, warning);
		float depth = mix(1.0 - fall, 0.0, strike);
		base.y = depth * (17.0 + seed * 12.0) + 6.0 * (1.0 - warning);
		up.xz = to_edge / max(dist, 0.1) * (0.09 + 0.23 * seed);
		base.xz += up.xz * base.y;
		width = (0.65 + seed) * (0.69 + warning * 0.58);
		height = width * (2.7 + 4.0 * seed);
		intensity = smoothstep(sanctuary.z + 0.35, sanctuary.z + 1.1, dist) * (0.56 + 0.59 * warning);
		intensity *= smoothstep(0.5, 3.5, distance(base, CAMERA_POSITION_WORLD));
	} else {
		float rise = fract(seed * 71.0 + age * 0.16);
		base.y = rise * (8.0 + 5.0 * seed);
		base.xz += vec2(sin(seed * 37.0 + age), cos(age * 0.76 + seed * 15.0)) * 0.57;
		if (surge > 0.0 && dist > sanctuary.z + 0.85) {
			base.y = (1.0 - surge) * (3.0 + 9.0 * seed);
			width += 1.96 * surge;
			height += 6.31 * surge;
			intensity += 0.53 * surge;
		}
	}
	vec3 world = base + INV_VIEW_MATRIX[0].xyz * VERTEX.x * width + up * (VERTEX.y + 0.5) * height;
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

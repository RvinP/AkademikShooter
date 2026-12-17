shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float spread;
varying vec2 lamp;

void vertex() {
	lamp = MODELVIEW_MATRIX[3].xy;
}

void fragment() {
	vec2 ray = VERTEX.xy / -VERTEX.z;
	vec2 shoulder = (ray - lamp / 1.65) / spread;
	vec2 shaft = (ray - lamp / 13.0) / spread;
	vec3 path = mat3(INV_VIEW_MATRIX) * vec3(ray, -1.0);
	vec3 cloud = CAMERA_POSITION_WORLD + path * 11.0;
	vec2 flow = vec2(age * 0.007, -age * 0.011);
	float silt = texture(grain, (cloud.xy + cloud.z * vec2(0.65, -0.42)) * 0.036 + flow).r;
	float streaks = texture(grain, vec2(dot(ray, vec2(0.53, 0.85)), age * 0.005)).r;
	float halo = exp(-2.8 * dot(shoulder, shoulder));
	float beam = 1.0 - smoothstep(0.16, 1.13, length(shaft) + (silt - 0.5) * 0.14);
	float scatter = halo * (0.25 + 0.68 * streaks) + beam * (0.28 + silt * 0.76);
	ALBEDO = vec3(0.46, 0.87, 0.91);
	ALPHA = 0.048 * scatter;
}

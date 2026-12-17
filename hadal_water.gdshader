shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float daylight;
uniform vec3 abyss : source_color;

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * -VIEW;
	vec3 far_water = ray + CAMERA_POSITION_WORLD * 0.003;
	vec2 flow = age * vec2(-0.003, 0.004);
	vec2 uv = far_water.xy + far_water.z * vec2(0.72, -0.34);
	float cloud = texture(grain, uv * 0.24 + flow).r;
	float veil = texture(grain, uv * 0.68 - flow * 1.9 + cloud * 0.08).r;
	float height = smoothstep(-0.68, 0.85, ray.y + 0.14 * (cloud - 0.5));
	vec2 slant = ray.xz - ray.y * vec2(-0.37, 0.12);
	float angle = atan(slant.y, slant.x) / TAU;
	float bands = texture(grain, vec2(3.0 * angle + 0.014 * veil, age * 0.006)).r;
	float shafts = smoothstep(0.32, 0.84, bands) * smoothstep(-0.34, 0.91, ray.y);
	float sun = exp(-3.1 * length(slant)) * smoothstep(0.0, 0.82, ray.y);
	vec3 ink = abyss * mix(0.16, 1.46, height) * (0.39 + 0.86 * cloud + 0.4 * veil);
	ink += vec3(0.015, 0.055, 0.067) * (shafts + sun * 0.71);
	if (daylight > 0.0) {
		vec2 swell = ray.xz / (0.46 + max(0.0, ray.y));
		float surface = texture(grain, swell * vec2(0.97, 1.76) + veil * 0.08 - flow * 4.0).r;
		float glint = exp(-31.0 * abs(surface - 0.54)) * smoothstep(0.28, 1.0, ray.y);
		ink += vec3(0.072, 0.19, 0.24) * daylight * height * (0.44 + cloud);
		ink += vec3(0.17, 0.36, 0.34) * daylight * (shafts * 0.76 + sun * (0.34 + surface) + 0.25 * glint);
	}
	ALBEDO = ink;
}

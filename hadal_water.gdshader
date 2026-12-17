shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float daylight = 1.0;
uniform vec3 abyss : source_color;

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * -VIEW;
	vec2 uv = ray.xz / (0.48 + max(0.0, ray.y));
	vec3 mist = texture(patina, uv * 0.38 + vec2(-age * 0.007, age * 0.014)).rgb;
	vec2 slant = ray.xz - ray.y * vec2(-0.37, 0.12);
	float column = atan(slant.y, slant.x) / TAU + 0.004 * mist.g;
	float beam = texture(patina, vec2(column * 6.0, age * 0.018)).r;
	float shafts = smoothstep(0.32, 0.8, beam) * smoothstep(-0.31, 0.94, ray.y);
	float surface = texture(patina, uv * vec2(0.79, 1.61) + mist.r * 0.045 - age * 0.015).b;
	float glint = exp(-30.0 * abs(surface - 0.54)) * smoothstep(0.28, 1.0, ray.y);
	float sun = exp(-2.8 * length(slant)) * smoothstep(0.0, 0.83, ray.y);
	vec3 ink = mix(vec3(0.003, 0.012, 0.025), vec3(0.084, 0.29, 0.34), smoothstep(-0.67, 0.72, ray.y));
	ink *= 0.68 + mist.r * 0.31 + mist.b * 0.28;
	ink += vec3(0.14, 0.32, 0.31) * (shafts * 0.65 + sun * (0.34 + surface) + 0.25 * glint);
	float haze = 0.39 + 0.5 * mist.b + 0.2 * mist.r + 0.11 * ray.y;
	ALBEDO = mix(abyss * haze, ink, daylight);
}

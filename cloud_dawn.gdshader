shader_type sky;

#include "res://cloud_air.gdshaderinc"

void sky() {
	vec3 ray = EYEDIR;
	float height = max(0.0, ray.y);
	vec2 uv = ray.xz / (0.32 + height) * vec2(0.27, 0.46);
	uv.y += 0.11 * texture(fleece, uv * 0.72).r;
	float cloud = texture(fleece, uv).r * 0.61 + texture(fleece, uv * 2.45).r * 0.26 + texture(fleece, uv * 6.9).r * 0.13;
	float flash = exp(-4.3 * length(ray - STORM_LIGHT));
	float gap = 1.0 - smoothstep(0.29, 0.68, cloud);
	float cobalt = 1.0 - smoothstep(0.52, 0.87, height);
	vec3 storm = vec3(0.014, 0.012, 0.051) + cobalt * gap * vec3(0.17, 0.31, 0.78);
	storm += vec3(0.62, 0.89, 1.29) * flash * (0.61 + gap);
	storm += vec3(0.35, 0.32, 0.54) * exp(-42.0 * abs(cloud - 0.41)) * cobalt * (0.29 + flash);
	COLOR = mix(horizon(ray), storm, smoothstep(0.0, 0.19, height));
}

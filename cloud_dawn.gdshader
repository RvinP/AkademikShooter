shader_type sky;

#include "res://cloud_air.gdshaderinc"

void sky() {
	vec3 ray = EYEDIR;
	float height = max(0.0, ray.y);
	vec3 blue = mix(vec3(0.28, 0.69, 0.895), vec3(0.105, 0.31, 0.65), smoothstep(0.14, 0.97, height));
	vec3 air = mix(horizon(ray), blue, smoothstep(0.0, 0.47, height));
	vec2 uv = ray.xz / (0.13 + height) * vec2(0.085, 0.28);
	uv.y += 0.075 * texture(fleece, uv * 0.64).r;
	float veil = texture(fleece, uv).r * 0.73 + texture(fleece, uv * 2.45).r * 0.27;
	float cirrus = smoothstep(0.5, 0.75, veil) * smoothstep(0.08, 0.36, height);
	air = mix(air, vec3(1.0, 0.948, 0.886), cirrus * 0.42);
	float radius = length(ray - DAWN);
	float halo = 0.86 * exp(-radius * radius * 6.7) * smoothstep(0.0, 0.14, height);
	air = mix(air, vec3(1.0, 0.753, 0.426), halo);
	air = mix(air, vec3(1.0, 0.941, 0.674), exp(-max(radius - 0.054, 0.0) * 11.0));
	COLOR = mix(air, vec3(1.0, 0.998, 0.91), 1.0 - smoothstep(0.054, 0.059, radius));
}
